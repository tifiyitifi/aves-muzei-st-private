/*
 * Copyright 2026 Aves contributors
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package deckers.thibault.aves.features.grouped_wallpaper

import android.app.KeyguardManager
import android.app.Notification
import android.app.PendingIntent
import android.app.WallpaperManager
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import deckers.thibault.aves.MainActivity
import deckers.thibault.aves.R

/**
 * The grouped wallpaper's notification, styled after Aves-ST's `fgw` bar.
 *
 * The layout family follows the keyguard and the user's default set: unlocked
 * shows the wallpaper actions unless Settings picks the group actions, and the
 * lock screen always shows the group actions. The expanded bar's first button
 * switches between the two sets, so both are reachable without the setting. The badge carries the group number,
 * the title the group name and the subtitle the photo on screen, so the
 * notification is useful without opening the app.
 *
 * A group switch and a lock are decided here, before the app has done any work:
 * switching only needs the rotation carried by `state.json`, and locking only
 * needs the group on screen. Both are shown at once and persisted in the
 * background, so the bar never appears to ignore a tap.
 *
 * The notification is posted by [GroupedLiveWallpaperService] only while it is
 * the system wallpaper; turning the grouped wallpaper off cancels it.
 */
object GroupedWallpaperNotification {
    private const val TAG = "AvesGroupedWallpaper"

    /**
     * Channel of the wallpaper bar.
     *
     * MIUI hides a silent notification on the lock screen even when it belongs to
     * a foreground service, so this channel keeps the system's default sound. The
     * notification itself is `setOnlyAlertOnce`, so a frame update never beeps:
     * only the first post after the service starts does. A channel's sound cannot
     * be changed after creation, hence the version suffix.
     *
     * The id must never change again. Some devices only show a channel on the lock
     * screen after the user marks it as important, and that choice is stored per
     * channel id: a new id would silently drop it and bring back the "no bar on
     * the lock screen" report.
     */
    const val CHANNEL_ID = "grouped_wallpaper_v3"

    /** Older channels, deleted so an upgraded install does not keep a silent one. */
    private val LEGACY_CHANNEL_IDS = listOf("grouped_wallpaper", "grouped_wallpaper_v2")

    const val NOTIFICATION_ID = 3

    /**
     * Id of the "the wallpaper stopped" hint.
     *
     * It is not the bar: the bar only exists while the wallpaper is bound, and this
     * notification exists exactly when it is not, so the two never replace each
     * other.
     */
    private const val RESTORE_HINT_ID = 0x5757

    /** The app route of the immersive wallpaper view. */
    private const val VIEW_ROUTE = "/grouped_wallpaper/view"
    private const val SHARE_ROUTE = "/grouped_wallpaper/share"

    /** The app route of the usage history. */
    private const val HISTORY_ROUTE = "/grouped_wallpaper/history"

    /** The app route of the wallpaper group page, where the wallpaper is applied. */
    private const val GROUPS_ROUTE = "/wallpaper_groups"

    /** The group page with the switch-lock PIN sheet already open. */
    private const val UNLOCK_ROUTE = "/wallpaper_groups/unlock"

    // Broadcast actions handled by GroupedWallpaperActionReceiver.
    const val ACTION_PREVIOUS_ARTWORK = "deckers.thibault.aves.grouped_wallpaper.PREVIOUS_ARTWORK"
    const val ACTION_NEXT_ARTWORK = "deckers.thibault.aves.grouped_wallpaper.NEXT_ARTWORK"
    const val ACTION_PREVIOUS_GROUP = "deckers.thibault.aves.grouped_wallpaper.PREVIOUS_GROUP"
    const val ACTION_NEXT_GROUP = "deckers.thibault.aves.grouped_wallpaper.NEXT_GROUP"

    /** Locks the group on screen, or opens the group that is already locked. */
    const val ACTION_TOGGLE_GROUP_LOCK = "deckers.thibault.aves.grouped_wallpaper.TOGGLE_GROUP_LOCK"

    /** Switches the button set; it no longer opens the group page. */
    const val ACTION_SWITCH_ACTIONS = "deckers.thibault.aves.grouped_wallpaper.SWITCH_ACTIONS"

    /** Applies the group the picker selected; it is the only switch that bakes. */
    const val ACTION_CONFIRM_GROUP = "deckers.thibault.aves.grouped_wallpaper.CONFIRM_GROUP"

    /** Drops the picker without switching. */
    const val ACTION_CANCEL_GROUP = "deckers.thibault.aves.grouped_wallpaper.CANCEL_GROUP"

    /**
     * How long a switch feedback stays when the new frame never arrives.
     *
     * A bake can fail; without a deadline the bar would keep saying "switching"
     * forever instead of returning to the group that is really drawing.
     */
    private const val PENDING_SWITCH_TIMEOUT_MILLIS = 20_000L

    /**
     * How long a lock may stay pending before the bar stops claiming it.
     *
     * The request file is the source of truth and is adopted on the next start,
     * so the flag only decides what the bar shows in the meantime.
     */
    private const val PENDING_LOCK_TIMEOUT_MILLIS = 30_000L

    /**
     * How long a photo switch may stay pending before the bar gives up on it.
     *
     * Same deadline as a group switch: a bake that never lands must not leave
     * the bar claiming a change that did not happen.
     */
    private const val PENDING_PHOTO_TIMEOUT_MILLIS = 20_000L

    /**
     * How long a group picker may stay open without a confirm or cancel.
     *
     * Longer than a switch because the user is walking the rotation, not waiting
     * for a bake; the bar reverts to the playing group when the deadline passes.
     */
    private const val PENDING_SELECTION_TIMEOUT_MILLIS = 30_000L

    /**
     * The group the picker is pointing at.
     *
     * It is deliberately separate from [PendingSwitch]: a selection has not
     * touched the wallpaper yet, while a pending switch is already baking.
     */
    private class GroupSelection(
        val targetGroupId: String,
        val targetNumber: Int,
        val targetName: String,
        val at: Long,
    )

    private class PendingSwitch(
        val targetGroupId: String,
        val targetNumber: Int,
        val targetName: String,
        val fromNumber: Int,
        val fromName: String,
    )

    /** A previous/next photo step that is still waiting for its frame. */
    private class PendingPhotoSwitch(
        val forward: Boolean,
        val fromSlotId: Int,
        val fromEntryId: Int,
    )

    @Volatile
    private var pendingSwitch: PendingSwitch? = null

    @Volatile
    private var pendingSwitchAt = 0L

    @Volatile
    private var pendingPhotoSwitch: PendingPhotoSwitch? = null

    @Volatile
    private var pendingPhotoSwitchAt = 0L

    @Volatile
    private var pendingLockGroupId: String? = null

    @Volatile
    private var pendingLockAt = 0L

    @Volatile
    private var selection: GroupSelection? = null

    private val handler = Handler(Looper.getMainLooper())

    /** Used to re-post from the timeout, when no service is holding a context. */
    @Volatile
    private var appContext: Context? = null

    private val clearStaleState = Runnable {
        val now = SystemClock.elapsedRealtime()
        var changed = false
        if (pendingSwitch != null && now - pendingSwitchAt > PENDING_SWITCH_TIMEOUT_MILLIS) {
            pendingSwitch = null
            changed = true
        }
        if (pendingPhotoSwitch != null && now - pendingPhotoSwitchAt > PENDING_PHOTO_TIMEOUT_MILLIS) {
            pendingPhotoSwitch = null
            changed = true
        }
        if (pendingLockGroupId != null && now - pendingLockAt > PENDING_LOCK_TIMEOUT_MILLIS) {
            pendingLockGroupId = null
            changed = true
        }
        val currentSelection = selection
        if (currentSelection != null && now - currentSelection.at > PENDING_SELECTION_TIMEOUT_MILLIS) {
            selection = null
            changed = true
        }
        if (changed) {
            Log.d(TAG, "notification.pending cleared by timeout")
            appContext?.let { refresh(it) }
        }
        // A lock outlives a switch or a photo step (30 s versus 20 s), so the
        // first deadline must re-arm for whatever is still pending instead of
        // leaving the bar claiming a lock that never landed.
        scheduleTimeout()
    }

    /** Badge colours; the group number picks one, so a group keeps its colour. */
    private val badgeColors = intArrayOf(
        0xFFF6BF26.toInt(),
        0xFF8AB4F8.toInt(),
        0xFF81C995.toInt(),
        0xFFF28B82.toInt(),
        0xFFC58AF9.toInt(),
        0xFF78D9EC.toInt(),
        0xFFFCAD70.toInt(),
        0xFFD7AEFB.toInt(),
    )

    private class NotificationButton(
        val viewId: Int,
        val iconRes: Int,
        val action: String?,
        val contentDescription: CharSequence,
        val enabled: Boolean = true,
        /** An app route to open instead of broadcasting [action]. */
        val page: String? = null,
    )

    fun ensureChannel(context: Context) {
        val channel = NotificationChannelCompat.Builder(CHANNEL_ID, NotificationManagerCompat.IMPORTANCE_HIGH)
            .setName(context.getString(R.string.grouped_wallpaper_channel_name))
            .setShowBadge(false)
            // MIUI's lock screen filters silent notifications out, even foreground
            // ones. The notification is `setOnlyAlertOnce`, so frame updates stay
            // quiet and only the first post after the service starts alerts.
            .setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION), null)
            .setVibrationEnabled(false)
            .build()
        val manager = NotificationManagerCompat.from(context)
        manager.createNotificationChannel(channel)
        LEGACY_CHANNEL_IDS.forEach { manager.deleteNotificationChannel(it) }
    }

    /**
     * A user toggle that switches the button set, or null to follow the keyguard.
     *
     * It mirrors the reference bar's "switch" action: the same five buttons are
     * reachable on the lock screen and while unlocked, instead of group actions
     * being locked to the keyguard.
     */
    @Volatile
    private var groupActionsOverride: Boolean? = null

    /**
     * Switches between the wallpaper actions and the group actions.
     *
     * The toggle is relative to what the bar is showing now, which already
     * accounts for the user's default set and the keyguard.
     */
    fun toggleGroupActions(context: Context, state: GroupedWallpaperFileState?) {
        // The picker belongs to the group actions; switching sets cancels it.
        selection = null
        groupActionsOverride = !usesGroupActions(context, state)
    }

    /** Returns to the keyguard's default set, after locking or unlocking. */
    fun resetGroupActionsOverride() {
        groupActionsOverride = null
        // The picker belongs to the group actions; a keyguard change ends it
        // rather than leaving confirm/cancel on a set that does not offer them.
        selection = null
    }

    /**
     * Moves the group picker one step without touching the wallpaper.
     *
     * The first tap selects the adjacent group; repeated taps walk the rotation.
     * Nothing is baked until the user confirms, so walking from group 1 to 5
     * never applies 2, 3 and 4 on the way.
     *
     * @return whether the bar now has a selection.
     */
    fun beginGroupSelection(context: Context, delta: Int): Boolean {
        val state = GroupedWallpaperStateFile.read(context) ?: return false
        // The bar greys these buttons, but a bar posted before the lock changed
        // can still send the step. The lock freezes switching, and a rotation of
        // one group has no target to select.
        if (state.switchLocked || state.groups.size <= 1) return false
        val baseGroupId = selectionFor(state)?.targetGroupId ?: state.groupId
        val target = GroupedGroupSelection.step(state.groups, baseGroupId, delta) ?: return false
        if (selection == null && target.id == state.groupId) return false
        selection = GroupSelection(target.id, target.number, target.name, SystemClock.elapsedRealtime())
        // A photo step that never landed must not outlive the group it belonged to.
        pendingPhotoSwitch = null
        scheduleTimeout()
        Log.i(TAG, "notification.select from=${state.groupId} target=${target.id}")
        refresh(context)
        return true
    }

    /**
     * Applies the selected group and returns it, or null when there is none.
     *
     * The returned id is what the receiver sends to the app; the pending switch
     * overlay shows the same target until its frame arrives.
     */
    fun takeGroupSelection(context: Context): GroupedWallpaperGroupFile? {
        val state = GroupedWallpaperStateFile.read(context) ?: return null
        val picking = selectionFor(state)
        if (picking == null) {
            // A stale picker (deadline, lock or vanished group) must leave the bar
            // too, not just the field.
            selection = null
            refresh(context)
            return null
        }
        selection = null
        if (picking.targetGroupId == state.groupId) {
            // The user walked back to the playing group: confirming is a cancel.
            scheduleTimeout()
            refresh(context)
            return null
        }
        pendingSwitch = PendingSwitch(
            targetGroupId = picking.targetGroupId,
            targetNumber = picking.targetNumber,
            targetName = picking.targetName,
            fromNumber = state.groupNumber,
            fromName = state.groupName,
        )
        pendingSwitchAt = SystemClock.elapsedRealtime()
        scheduleTimeout()
        Log.i(TAG, "notification.confirm from=${state.groupId} to=${picking.targetGroupId}")
        refresh(context)
        return GroupedWallpaperGroupFile(picking.targetGroupId, picking.targetNumber, picking.targetName)
    }

    /** Drops the picker; the playing group is untouched. */
    fun cancelGroupSelection(context: Context): Boolean {
        if (selection == null) return false
        selection = null
        scheduleTimeout()
        refresh(context)
        return true
    }

    /**
     * The selection the bar should still show, or null once it is stale.
     *
     * A lock turning on or a selected group disappearing ends the picker: the
     * confirm would otherwise send a target the app must refuse.
     */
    private fun selectionFor(state: GroupedWallpaperFileState): GroupSelection? {
        val current = selection ?: return null
        if (SystemClock.elapsedRealtime() - current.at > PENDING_SELECTION_TIMEOUT_MILLIS) {
            selection = null
            return null
        }
        if (state.switchLocked || state.groups.none { it.id == current.targetGroupId }) {
            selection = null
            return null
        }
        return current
    }

    /**
     * Shows "switching to the previous/next photo" until the frame arrives.
     *
     * Only called when the renderer could not promote at once, so a step that
     * lands immediately never flashes the label. The subtitle keeps naming the
     * photo on screen: the name changes when the new frame lands.
     */
    fun beginPhotoSwitch(context: Context, forward: Boolean) {
        val state = GroupedWallpaperStateFile.read(context) ?: return
        val slot = if (GroupedLiveWallpaperService.displayedSlot >= 0) state.slot(GroupedLiveWallpaperService.displayedSlot) else state.currentSlot
        if (slot == null) return
        pendingPhotoSwitch = PendingPhotoSwitch(forward = forward, fromSlotId = slot.id, fromEntryId = slot.entryId)
        pendingPhotoSwitchAt = SystemClock.elapsedRealtime()
        scheduleTimeout()
        Log.i(TAG, "notification.photo-switch forward=$forward from=${slot.id}/${slot.entryId}")
        refresh(context)
    }

    /**
     * Shows the lock at once and records the request for the app.
     *
     * @return whether there is a group to lock.
     */
    fun beginGroupLock(context: Context): Boolean {
        val state = GroupedWallpaperStateFile.read(context) ?: return false
        // Group 0 has no real group to protect: locking it would pin the "all
        // images" placeholder and leave nothing to browse.
        if (state.groupId.isEmpty() || state.groupNumber <= 0) return false
        // The file is the durable half: the app adopts it even if it was not
        // listening, so a lock tapped while it slept is never lost.
        GroupedWallpaperStateFile.writeLockRequest(context, state.groupId)
        pendingLockGroupId = state.groupId
        pendingLockAt = SystemClock.elapsedRealtime()
        scheduleTimeout()
        Log.i(TAG, "notification.lock group=${state.groupId}")
        refresh(context)
        return true
    }

    /** Re-posts the bar from the state on disk. */
    fun refresh(context: Context) {
        if (GroupedLiveWallpaperService.isRunning) {
            GroupedLiveWallpaperService.refreshNotification()
            return
        }
        val state = GroupedWallpaperStateFile.read(context) ?: return
        // The fallback has no foreground service to switch, but it still must not
        // post a bar on a surface the user excluded.
        val keyguard = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!GroupedNotificationPolicy.shouldPost(state.notificationOnLockScreen, state.notificationInShade, keyguard.isKeyguardLocked, power.isInteractive)) {
            cancel(context)
            return
        }
        // The bar outlives the service, so this fallback has to describe the same
        // surface the service would: on the lock screen that is the decoy, never
        // the home photo the user is hiding.
        val splitLock = GroupedLiveWallpaperService.lockScreenVisible && (state.lock != null || state.lockRangeId.isNotEmpty())
        update(context, state, if (splitLock) state.lock else state.currentSlot, lock = splitLock)
    }

    private fun scheduleTimeout() {
        handler.removeCallbacks(clearStaleState)
        val now = SystemClock.elapsedRealtime()
        val nextDeadline = listOfNotNull(
            pendingSwitch?.let { pendingSwitchAt + PENDING_SWITCH_TIMEOUT_MILLIS },
            pendingPhotoSwitch?.let { pendingPhotoSwitchAt + PENDING_PHOTO_TIMEOUT_MILLIS },
            pendingLockGroupId?.let { pendingLockAt + PENDING_LOCK_TIMEOUT_MILLIS },
            selection?.let { it.at + PENDING_SELECTION_TIMEOUT_MILLIS },
        ).minOrNull() ?: return
        handler.postDelayed(clearStaleState, (nextDeadline - now).coerceAtLeast(0L))
    }

    /**
     * The switch the bar should still show, or null once it has arrived.
     *
     * Cleared here (not only on a timer) so a state that names the target ends the
     * feedback in the same pass that reads it.
     */
    private fun pendingSwitchFor(state: GroupedWallpaperFileState): PendingSwitch? {
        val pending = pendingSwitch ?: return null
        if (state.groupId == pending.targetGroupId || SystemClock.elapsedRealtime() - pendingSwitchAt > PENDING_SWITCH_TIMEOUT_MILLIS) {
            pendingSwitch = null
            return null
        }
        return pending
    }

    /**
     * The photo switch the bar should still show, or null once its frame arrived.
     *
     * Cleared here (not only on a timer) so the pass that reads a new state ends
     * the feedback in the same pass that shows the new photo.
     */
    private fun pendingPhotoSwitchFor(slot: GroupedWallpaperSlotFile?): PendingPhotoSwitch? {
        val pending = pendingPhotoSwitch ?: return null
        val samePhoto = GroupedPhotoSwitchPending.isSamePhoto(pending.fromSlotId, pending.fromEntryId, slot?.id, slot?.entryId)
        if (!GroupedPhotoSwitchPending.stillWaiting(samePhoto, SystemClock.elapsedRealtime() - pendingPhotoSwitchAt, PENDING_PHOTO_TIMEOUT_MILLIS)) {
            pendingPhotoSwitch = null
            return null
        }
        return pending
    }

    /**
     * Whether the group on screen is the locked one.
     *
     * A lock set on another group still protects switching, but it is not this
     * group's own lock: the lock button then offers to lock the group actually
     * showing instead of pretending it already is. An empty id is a legacy
     * state from before the locked group was recorded, so it keeps the old
     * "the switch lock is on" meaning.
     */
    private fun lockedFor(state: GroupedWallpaperFileState): Boolean {
        if (state.switchLocked && (state.switchLockedGroupId.isEmpty() || state.switchLockedGroupId == state.groupId)) {
            // The lock is persisted: a pending one for the same group has done its
            // job and must not outlive it.
            pendingLockGroupId = null
            return true
        }
        val pending = pendingLockGroupId ?: return false
        if (pending != state.groupId || SystemClock.elapsedRealtime() - pendingLockAt > PENDING_LOCK_TIMEOUT_MILLIS) {
            pendingLockGroupId = null
            return false
        }
        return true
    }

    /** Drops the pending overlays, so a fresh service starts from the state. */
    fun resetPending() {
        pendingSwitch = null
        pendingPhotoSwitch = null
        pendingLockGroupId = null
        selection = null
        handler.removeCallbacks(clearStaleState)
    }

    private fun isKeyguardLocked(context: Context): Boolean = (context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager).isKeyguardLocked

    /**
     * The button set on screen: the user's switch, else the keyguard, else the
     * default the user picked in Settings.
     *
     * The lock screen comes before the setting on purpose: it always offers the
     * group actions, so a screen lock can never leave the group the lock is
     * protecting. Without a state (nothing baked yet) the wallpaper actions are
     * assumed, which is what the bar shows before the app runs.
     */
    private fun usesGroupActions(context: Context, state: GroupedWallpaperFileState?): Boolean =
        groupActionsOverride ?: (isKeyguardLocked(context) || state?.prefersGroupActions == true)

    /**
     * Everything the bar shows, as one string.
     *
     * The service re-reads `state.json` on every frame load, and re-posting an
     * unchanged bar hundreds of times a day is what made MIUI rate-limit the
     * app's notifications (and then hide them on the lock screen). Posting only
     * when this key changes keeps the bar identical on screen while the counter
     * stays quiet.
     */
    fun contentKey(context: Context, state: GroupedWallpaperFileState, slot: GroupedWallpaperSlotFile?, lock: Boolean = false): String = buildString {
        append(state.status).append('|')
        append(lock).append('|')
        append(state.groupNumber).append('|')
        append(state.groupName).append('|')
        // The limit greys the "previous" button, so it is part of what the bar
        // shows: without it a changed limit would not re-post the bar.
        append(state.historyLimit).append('|')
        // The button uses canRegress, which also needs a known previous slot:
        // the stack can gain one without the limit or the current slot changing.
        append(state.canRegress).append('|')
        // The switch lock greys the group buttons, independently of which group
        // the lock was set on.
        append(state.switchLocked).append('|')
        // The lock icon compares the group on screen with the locked group, so
        // both ids and the effective answer are part of what the bar shows.
        append(state.groupId).append('|')
        append(state.switchLockedGroupId).append('|')
        // A pending lock is part of it too: the tap has to show at once.
        append(lockedFor(state)).append('|')
        // The switch feedback lasts a bake, and ends when the target arrives.
        val pending = pendingSwitchFor(state)
        append(pending?.targetGroupId ?: "").append('|')
        // A pending photo step is part of what the bar shows, and so is its
        // direction: "previous" and "next" read differently.
        val pendingPhoto = pendingPhotoSwitchFor(slot)
        append(pendingPhoto?.forward).append('|')
        // The picker changes the title, the badge and the last two buttons, so
        // its target is part of what the bar shows.
        append(selectionFor(state)?.targetGroupId ?: "").append('|')
        // A renamed, added or removed group changes the rotation the tap walks;
        // name and number are display text, not ids the app can resolve later.
        append(state.groups.joinToString(",") { "${it.id}:${it.number}:${it.name}" }).append('|')
        append(usesGroupActions(context, state)).append('|')
        append(slot?.id ?: -1).append('|')
        append(slot?.entryId ?: -1).append('|')
        append(slot?.title ?: "")
    }

    /**
     * Posts or updates the notification for [state].
     *
     * [slot] is the photo on screen, which can be a slot the renderer promoted
     * natively before Dart wrote a new state. It is null when nothing is baked.
     */
    fun update(context: Context, state: GroupedWallpaperFileState, slot: GroupedWallpaperSlotFile?, lock: Boolean = false) {
        if (state.status == GroupedWallpaperFileState.STATUS_DISABLED) {
            cancel(context)
            return
        }
        val manager = NotificationManagerCompat.from(context)
        if (!manager.areNotificationsEnabled()) return

        val notification = build(context, state, slot, lock = lock) ?: return
        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (t: Throwable) {
            // A missing POST_NOTIFICATIONS grant or a disabled channel must never
            // take the wallpaper service down.
            Log.w(TAG, "failed to post the grouped wallpaper notification", t)
        }
    }

    /**
     * Builds the notification for [state], or null when the wallpaper is off.
     *
     * [GroupedLiveWallpaperService] passes it to `startForeground`; [update] posts
     * the same notification outside the foreground-service path.
     */
    fun build(context: Context, state: GroupedWallpaperFileState, slot: GroupedWallpaperSlotFile?, lock: Boolean = false): Notification? {
        if (state.status == GroupedWallpaperFileState.STATUS_DISABLED) return null
        ensureChannel(context)
        appContext = context.applicationContext

        val pending = pendingSwitchFor(state)
        val pendingPhoto = pendingPhotoSwitchFor(slot)
        val picking = selectionFor(state)
        val text = barText(context, state, slot, pending, pendingPhoto, picking)
        val groupActions = usesGroupActions(context, state)
        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentIntent(contentIntent(context))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            // The content is the wallpaper's own group and photo name, so it can
            // stay readable on the lock screen instead of being redacted.
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            // Android 12+ otherwise holds a foreground-service notification back
            // for about ten seconds, which reads as "the lock screen has no bar".
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            // The bar is a custom RemoteViews layout, so `android.title` and
            // `android.text` used to be null. MIUI/HyperOS scores those fields when
            // it decides whether a notification is important enough for the lock
            // screen, so the standard fields carry the same text even though the
            // custom view is what is drawn.
            .setContentTitle(text.title)
            .setContentText(text.text)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setCustomContentView(
                buildViews(context, big = false, groupActions = groupActions, state = state, slot = slot, lock = lock, pending = pending, pendingPhoto = pendingPhoto, selection = picking, text = text),
            )
            .setCustomBigContentView(
                buildViews(context, big = true, groupActions = groupActions, state = state, slot = slot, lock = lock, pending = pending, pendingPhoto = pendingPhoto, selection = picking, text = text),
            )
            .build()
    }

    /** The group and photo description shared by the custom views and the standard fields. */
    private class BarText(val title: String, val text: String)

    private fun barText(
        context: Context,
        state: GroupedWallpaperFileState,
        slot: GroupedWallpaperSlotFile?,
        pending: PendingSwitch?,
        pendingPhoto: PendingPhotoSwitch?,
        selection: GroupSelection?,
    ): BarText {
        val fallback = context.getString(R.string.grouped_wallpaper_notification_fallback_title)
        val title = when {
            pending != null -> context.getString(R.string.grouped_wallpaper_switching_title)
            pendingPhoto != null -> context.getString(
                if (pendingPhoto.forward) R.string.grouped_wallpaper_switching_next_title else R.string.grouped_wallpaper_switching_previous_title,
            )
            selection != null -> context.getString(R.string.grouped_wallpaper_select_group_title)
            else -> state.groupName.ifBlank { fallback }
        }
        val text = when {
            pending != null -> context.getString(
                R.string.grouped_wallpaper_switching_text,
                pending.fromNumber,
                pending.fromName.ifBlank { fallback },
                pending.targetNumber,
                pending.targetName.ifBlank { fallback },
            )
            selection != null -> context.getString(
                R.string.grouped_wallpaper_select_group_text,
                selection.targetNumber,
                selection.targetName.ifBlank { fallback },
            )
            // A photo step keeps the name on screen: only the title says what is
            // happening, and the name updates when the new frame lands.
            slot == null -> context.getString(R.string.grouped_wallpaper_notification_no_photo)
            else -> slot.title.ifBlank { fallback }
        }
        return BarText(title, text)
    }

    /**
     * Cancels the notification.
     *
     * This cannot remove a foreground-service notification: the service has to
     * call `stopForeground` first, which it does when the wallpaper is turned off.
     */
    fun cancel(context: Context) {
        try {
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
        } catch (t: Throwable) {
            Log.w(TAG, "failed to cancel the grouped wallpaper notification", t)
        }
    }

    /**
     * Tells the user the wallpaper stopped, and where to bring it back.
     *
     * Only the fallback: when the wallpaper can be bound silently there is nothing
     * to announce. It shares the bar's channel so the two do not split into two
     * entries in the system's notification settings.
     */
    fun postRestoreHint(context: Context) {
        ensureChannel(context)
        val manager = NotificationManagerCompat.from(context)
        if (!manager.areNotificationsEnabled()) return

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(context.getString(R.string.grouped_wallpaper_restore_hint_title))
            .setContentText(context.getString(R.string.grouped_wallpaper_restore_hint_text))
            .setContentIntent(pageIntent(context, GROUPS_ROUTE, pageRequestCode(GROUPS_ROUTE)))
            .addAction(0, context.getString(R.string.grouped_wallpaper_restore_hint_action), chooserIntent(context))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .build()
        try {
            manager.notify(RESTORE_HINT_ID, notification)
        } catch (t: Throwable) {
            // A missing POST_NOTIFICATIONS grant must never fail the restore path.
            Log.w(TAG, "failed to post the grouped wallpaper restore hint", t)
        }
    }

    /** Drops the hint, because the wallpaper is bound again or the user acted on it. */
    fun cancelRestoreHint(context: Context) {
        try {
            NotificationManagerCompat.from(context).cancel(RESTORE_HINT_ID)
        } catch (t: Throwable) {
            Log.w(TAG, "failed to cancel the grouped wallpaper restore hint", t)
        }
    }

    /**
     * Opens the system's live wallpaper list.
     *
     * The generic chooser is used rather than the per-component preview: MIUI closes
     * that preview immediately, so the action would look like it did nothing.
     */
    private fun chooserIntent(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        10,
        Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /**
     * Opens the immersive view of the photo on screen, like the view gesture
     * does: the view is the app's root route, so back leaves to the desktop and
     * the group page is pushed from the view rather than sitting below it.
     */
    private fun contentIntent(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .putExtra(MainActivity.EXTRA_KEY_PAGE, VIEW_ROUTE)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun actionIntent(context: Context, action: String, requestCode: Int): PendingIntent = PendingIntent.getBroadcast(
        context,
        requestCode,
        Intent(context, GroupedWallpaperActionReceiver::class.java).setAction(action),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /**
     * Opens an app page from a button.
     *
     * The bar cannot broadcast this: the page has to be pushed over the app, so
     * the intent is the same cold-start route the notification's content uses.
     */
    private fun pageIntent(context: Context, page: String, requestCode: Int): PendingIntent = PendingIntent.getActivity(
        context,
        requestCode,
        Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .putExtra(MainActivity.EXTRA_KEY_PAGE, page)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun buildViews(
        context: Context,
        big: Boolean,
        groupActions: Boolean,
        state: GroupedWallpaperFileState,
        slot: GroupedWallpaperSlotFile?,
        lock: Boolean = false,
        pending: PendingSwitch? = null,
        pendingPhoto: PendingPhotoSwitch? = null,
        selection: GroupSelection? = null,
        text: BarText,
    ): RemoteViews {
        val layout = if (big) R.layout.grouped_wallpaper_notification_big else R.layout.grouped_wallpaper_notification_normal
        val views = RemoteViews(context.packageName, layout)
        val switching = pending != null || pendingPhoto != null
        // A legacy `locked` state still shows and navigates its photos: the range
        // lock protects editing, not the wallpaper. Only the group buttons need
        // the stricter "ready", so an old locked file cannot offer a group switch
        // the app may refuse.
        val ready = state.status == GroupedWallpaperFileState.STATUS_READY && !switching
        // The decoy has no home queue to step through: on the lock screen the bar's
        // priority is switching groups, and a photo button there would change the
        // wallpaper the user is not looking at.
        val navigable = (state.status == GroupedWallpaperFileState.STATUS_READY || state.status == GroupedWallpaperFileState.STATUS_LOCKED) && !switching && !lock

        val badge = when {
            pending != null -> pending.targetNumber
            selection != null -> selection.targetNumber
            slot == null -> null
            else -> state.groupNumber
        }
        views.setTextViewText(
            R.id.grouped_notification_status,
            if (badge == null) context.getString(R.string.grouped_wallpaper_notification_badge_empty) else badge.toString(),
        )
        views.setInt(R.id.grouped_notification_status, "setBackgroundColor", badgeColor(badge ?: state.groupNumber))
        views.setTextViewText(R.id.grouped_notification_title, text.title)
        views.setTextViewText(R.id.grouped_notification_text, text.text)

        val buttons = when {
            selection != null -> selectionButtons(context, big)
            groupActions -> levelButtons(context, big, state, ready, navigable, switching, lockSurface = lock)
            else -> // With recording off the engine refuses "previous", so the bar greys
                // the button instead of offering an action that does nothing.
                entryButtons(context, big, navigable, canPrevious = navigable && state.canRegress)
        }
        for (button in buttons) {
            views.setImageViewResource(button.viewId, button.iconRes)
            views.setContentDescription(button.viewId, button.contentDescription)
            views.setViewVisibility(button.viewId, View.VISIBLE)
            views.setInt(button.viewId, "setAlpha", if (button.enabled) 255 else 100)
            val pendingIntent = when {
                !button.enabled -> null
                button.page != null -> pageIntent(context, button.page, pageRequestCode(button.page))
                button.action != null -> actionIntent(context, button.action, requestCode(button.action))
                else -> null
            }
            views.setOnClickPendingIntent(button.viewId, pendingIntent)
        }
        return views
    }

    /**
     * Unlocked layout: photo actions, the usage record and copy & share.
     *
     * The copy button opens the app's share route instead of copying natively:
     * the share pipeline, its preset and its confirmation all live in Dart.
     */
    private fun entryButtons(context: Context, big: Boolean, navigable: Boolean, canPrevious: Boolean): List<NotificationButton> {
        val previous = NotificationButton(
            R.id.grouped_notification_button_1,
            R.drawable.baseline_pre_24,
            ACTION_PREVIOUS_ARTWORK,
            context.getString(R.string.grouped_wallpaper_action_previous),
            enabled = canPrevious,
        )
        val next = NotificationButton(
            R.id.grouped_notification_button_2,
            R.drawable.baseline_next_24,
            ACTION_NEXT_ARTWORK,
            context.getString(R.string.grouped_wallpaper_action_next),
            enabled = navigable,
        )
        val copy = NotificationButton(
            R.id.grouped_notification_button_3,
            R.drawable.baseline_copy_all_24,
            null,
            context.getString(R.string.grouped_wallpaper_action_copy),
            page = SHARE_ROUTE,
        )
        val used = NotificationButton(
            R.id.grouped_notification_button_4,
            R.drawable.baseline_auto_stories_24,
            null,
            context.getString(R.string.grouped_wallpaper_action_used),
            page = HISTORY_ROUTE,
        )
        if (!big) return listOf(previous, next, copy, used)
        return listOf(
            NotificationButton(
                R.id.grouped_notification_button_1,
                R.drawable.baseline_menu_open_24,
                ACTION_SWITCH_ACTIONS,
                context.getString(R.string.grouped_wallpaper_action_switch_actions),
            ),
            NotificationButton(
                R.id.grouped_notification_button_2,
                R.drawable.baseline_pre_24,
                ACTION_PREVIOUS_ARTWORK,
                context.getString(R.string.grouped_wallpaper_action_previous),
                enabled = canPrevious,
            ),
            NotificationButton(
                R.id.grouped_notification_button_3,
                R.drawable.baseline_next_24,
                ACTION_NEXT_ARTWORK,
                context.getString(R.string.grouped_wallpaper_action_next),
                enabled = navigable,
            ),
            NotificationButton(
                R.id.grouped_notification_button_4,
                R.drawable.baseline_copy_all_24,
                null,
                context.getString(R.string.grouped_wallpaper_action_copy),
                page = SHARE_ROUTE,
            ),
            NotificationButton(
                R.id.grouped_notification_button_5,
                R.drawable.baseline_auto_stories_24,
                null,
                context.getString(R.string.grouped_wallpaper_action_used),
                page = HISTORY_ROUTE,
            ),
        )
    }

    /**
     * Picker layout: walk the rotation, then confirm or cancel.
     *
     * The lock and the photo step give way to confirm and cancel, so the extra
     * buttons are not offered while the bar is only choosing a target. The
     * expanded layout keeps its button-set switch first.
     */
    private fun selectionButtons(context: Context, big: Boolean): List<NotificationButton> {
        val previousGroup = NotificationButton(
            R.id.grouped_notification_button_1,
            R.drawable.baseline_arrow_downward_24,
            ACTION_PREVIOUS_GROUP,
            context.getString(R.string.grouped_wallpaper_action_previous_group),
        )
        val nextGroup = NotificationButton(
            R.id.grouped_notification_button_2,
            R.drawable.baseline_arrow_upward_24,
            ACTION_NEXT_GROUP,
            context.getString(R.string.grouped_wallpaper_action_next_group),
        )
        val confirm = NotificationButton(
            R.id.grouped_notification_button_3,
            R.drawable.baseline_check_24,
            ACTION_CONFIRM_GROUP,
            context.getString(R.string.grouped_wallpaper_action_confirm),
        )
        val cancel = NotificationButton(
            R.id.grouped_notification_button_4,
            R.drawable.baseline_close_24,
            ACTION_CANCEL_GROUP,
            context.getString(R.string.grouped_wallpaper_action_cancel),
        )
        if (!big) return listOf(previousGroup, nextGroup, confirm, cancel)
        return listOf(
            NotificationButton(
                R.id.grouped_notification_button_1,
                R.drawable.baseline_menu_open_24,
                ACTION_SWITCH_ACTIONS,
                context.getString(R.string.grouped_wallpaper_action_switch_actions),
            ),
            NotificationButton(
                R.id.grouped_notification_button_2,
                R.drawable.baseline_arrow_downward_24,
                ACTION_PREVIOUS_GROUP,
                context.getString(R.string.grouped_wallpaper_action_previous_group),
            ),
            NotificationButton(
                R.id.grouped_notification_button_3,
                R.drawable.baseline_arrow_upward_24,
                ACTION_NEXT_GROUP,
                context.getString(R.string.grouped_wallpaper_action_next_group),
            ),
            NotificationButton(
                R.id.grouped_notification_button_4,
                R.drawable.baseline_check_24,
                ACTION_CONFIRM_GROUP,
                context.getString(R.string.grouped_wallpaper_action_confirm),
            ),
            NotificationButton(
                R.id.grouped_notification_button_5,
                R.drawable.baseline_close_24,
                ACTION_CANCEL_GROUP,
                context.getString(R.string.grouped_wallpaper_action_cancel),
            ),
        )
    }

    /**
     * Locked layout: group actions and the group lock.
     *
     * The lock is the group-switch lock, not a freeze: tapping it while unlocked
     * locks the group at once, and tapping it while locked opens the page that
     * asks for the PIN. The group buttons grey out as soon as the lock is set, so
     * the bar never offers a switch the app would refuse.
     */
    private fun levelButtons(
        context: Context,
        big: Boolean,
        state: GroupedWallpaperFileState,
        ready: Boolean,
        navigable: Boolean,
        switching: Boolean,
        lockSurface: Boolean = false,
    ): List<NotificationButton> {
        // The switch lock freezes the group buttons even when the locked group is
        // another one; only the lock icon compares the current group with it.
        val canSwitch = !state.switchLocked && !switching && state.groups.size > 1
        val locked = lockedFor(state)
        val previousGroup = NotificationButton(
            R.id.grouped_notification_button_1,
            R.drawable.baseline_arrow_downward_24,
            ACTION_PREVIOUS_GROUP,
            context.getString(R.string.grouped_wallpaper_action_previous_group),
            enabled = canSwitch,
        )
        val nextGroup = NotificationButton(
            R.id.grouped_notification_button_2,
            R.drawable.baseline_arrow_upward_24,
            ACTION_NEXT_GROUP,
            context.getString(R.string.grouped_wallpaper_action_next_group),
            enabled = canSwitch,
        )
        val lock = groupLockButton(context, state, locked, ready)
        val next = NotificationButton(
            R.id.grouped_notification_button_4,
            R.drawable.baseline_next_24,
            ACTION_NEXT_ARTWORK,
            context.getString(R.string.grouped_wallpaper_action_next),
            // The decoy is not the queue the user is looking at: on the lock
            // surface a photo step would change the hidden home wallpaper.
            enabled = navigable && !lockSurface,
        )
        if (!big) return listOf(previousGroup, nextGroup, lock, next)
        return listOf(
            NotificationButton(
                R.id.grouped_notification_button_1,
                R.drawable.baseline_menu_open_24,
                ACTION_SWITCH_ACTIONS,
                context.getString(R.string.grouped_wallpaper_action_switch_actions),
            ),
            NotificationButton(
                R.id.grouped_notification_button_2,
                R.drawable.baseline_arrow_downward_24,
                ACTION_PREVIOUS_GROUP,
                context.getString(R.string.grouped_wallpaper_action_previous_group),
                enabled = canSwitch,
            ),
            NotificationButton(
                R.id.grouped_notification_button_3,
                R.drawable.baseline_arrow_upward_24,
                ACTION_NEXT_GROUP,
                context.getString(R.string.grouped_wallpaper_action_next_group),
                enabled = canSwitch,
            ),
            // The expanded layout only differs by the view ids: the lock is the
            // fourth button and the photo step the fifth.
            NotificationButton(
                R.id.grouped_notification_button_4,
                lock.iconRes,
                lock.action,
                lock.contentDescription,
                enabled = lock.enabled,
                page = lock.page,
            ),
            NotificationButton(
                R.id.grouped_notification_button_5,
                R.drawable.baseline_next_24,
                ACTION_NEXT_ARTWORK,
                context.getString(R.string.grouped_wallpaper_action_next),
                enabled = navigable && !lockSurface,
            ),
        )
    }

    /**
     * The lock button: unlock the current group when it is the locked one, or
     * move the lock to the group actually showing.
     *
     * The unlock path is an activity intent rather than a broadcast that starts
     * the app: Android 12+ can block a background activity start from a receiver,
     * and then the button would silently do nothing.
     */
    private fun groupLockButton(context: Context, state: GroupedWallpaperFileState, locked: Boolean, ready: Boolean): NotificationButton = NotificationButton(
        R.id.grouped_notification_button_3,
        if (locked) R.drawable.baseline_lock_24 else R.drawable.baseline_lock_open_24,
        if (locked) null else ACTION_TOGGLE_GROUP_LOCK,
        context.getString(if (locked) R.string.grouped_wallpaper_action_unlock else R.string.grouped_wallpaper_action_lock),
        enabled = locked || (ready && state.groupNumber > 0),
        page = if (locked) UNLOCK_ROUTE else null,
    )

    private fun requestCode(action: String): Int = when (action) {
        ACTION_PREVIOUS_ARTWORK -> 1
        ACTION_NEXT_ARTWORK -> 2
        ACTION_PREVIOUS_GROUP -> 3
        ACTION_NEXT_GROUP -> 4
        ACTION_TOGGLE_GROUP_LOCK -> 5
        ACTION_CONFIRM_GROUP -> 12
        ACTION_CANCEL_GROUP -> 13
        else -> 6
    }

    /**
     * A stable request code per page, so two page buttons never share one
     * `PendingIntent` and overwrite each other's route.
     */
    private fun pageRequestCode(page: String): Int = when (page) {
        HISTORY_ROUTE -> 7
        VIEW_ROUTE -> 8
        SHARE_ROUTE -> 9
        UNLOCK_ROUTE -> 11
        else -> 10
    }

    private fun badgeColor(number: Int): Int = badgeColors[(number.coerceAtLeast(0)) % badgeColors.size]
}
