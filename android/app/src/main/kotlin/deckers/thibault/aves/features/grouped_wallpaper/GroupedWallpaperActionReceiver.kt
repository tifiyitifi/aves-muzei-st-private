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

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import deckers.thibault.aves.features.live_wallpaper_refill.LiveWallpaperRefillScheduler
import deckers.thibault.aves.features.live_wallpaper_refill.LiveWallpaperTarget

/**
 * Runs the grouped wallpaper notification's actions.
 *
 * A live wallpaper has no Activity and may not be running when the notification
 * is tapped, so actions are broadcasts rather than direct calls. "Next photo"
 * first tries the live renderer (instant, like a double tap); the button-set
 * switch is applied to the bar in place; everything else goes to the mounted app
 * when it is listening and to the headless worker when it is not.
 */
class GroupedWallpaperActionReceiver : BroadcastReceiver() {
    private companion object {
        const val TAG = "AvesGroupedWallpaper"

        const val COMMAND_PREVIOUS_ARTWORK = "previousArtwork"
        const val COMMAND_NEXT_ARTWORK = "nextArtwork"
        const val COMMAND_LOCK_GROUP = "lockGroup"

        /** Prefix of the confirmed target, followed by the group id. */
        const val COMMAND_SWITCH_GROUP_TO_PREFIX = "switchGroupTo:"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            GroupedWallpaperNotification.ACTION_NEXT_ARTWORK -> nextArtwork(context)
            GroupedWallpaperNotification.ACTION_PREVIOUS_ARTWORK -> previousArtwork(context)
            GroupedWallpaperNotification.ACTION_PREVIOUS_GROUP -> selectGroup(context, -1)
            GroupedWallpaperNotification.ACTION_NEXT_GROUP -> selectGroup(context, 1)
            GroupedWallpaperNotification.ACTION_CONFIRM_GROUP -> confirmGroupSelection(context)
            GroupedWallpaperNotification.ACTION_CANCEL_GROUP -> GroupedWallpaperNotification.cancelGroupSelection(context)
            GroupedWallpaperNotification.ACTION_TOGGLE_GROUP_LOCK -> toggleGroupLock(context)
            GroupedWallpaperNotification.ACTION_SWITCH_ACTIONS -> switchActions(context)
        }
    }

    /**
     * Switches the notification between photo actions and group actions.
     *
     * The bar belongs to the running service, so the toggle is applied there and
     * the notification re-posted from the state it already holds. Without a
     * running service there is no bar to switch, and opening the group page keeps
     * the tap useful instead of dropping it.
     */
    private fun switchActions(context: Context) {
        if (!GroupedLiveWallpaperService.isRunning) {
            GroupedWallpaperAppBridge.requestGroupPage(context)
            return
        }
        GroupedWallpaperNotification.toggleGroupActions(context, GroupedWallpaperStateFile.read(context))
        GroupedLiveWallpaperService.refreshNotification()
    }

    /**
     * Promotes the prefetched slot without waiting for a bake.
     *
     * The promotion already wrote `runtime.json`, so a running app only has to
     * refill; without one the background worker does it. When the renderer
     * cannot move (turned off, or the slot is not uploaded yet), the engine's
     * own command takes over and the action is never silently lost.
     */
    private fun nextArtwork(context: Context) {
        if (GroupedWallpaperRenderBus.advance()) {
            // The renderer moved the frame without reporting it; the bar asks it
            // directly so the title and badge describe the new photo at once.
            GroupedLiveWallpaperService.refreshNotification()
            if (!GroupedWallpaperAppBridge.requestSync()) {
                LiveWallpaperRefillScheduler.enqueueTapRefill(context, LiveWallpaperTarget.GROUPED)
            }
            return
        }
        GroupedWallpaperNotification.beginPhotoSwitch(context, forward = true)
        command(context, COMMAND_NEXT_ARTWORK)
    }

    /**
     * Steps to the older usage record without waiting for a bake.
     *
     * The neighbour is queued and its texture already uploaded, so this is the
     * same instant path as a forward tap; the app only has to refill the frame it
     * left behind. When the renderer cannot move (no engine, or the neighbour was
     * not baked yet) the engine's own command takes over.
     */
    private fun previousArtwork(context: Context) {
        if (GroupedWallpaperRenderBus.previous()) {
            // Same as "next": the bar follows the slot the renderer moved to.
            GroupedLiveWallpaperService.refreshNotification()
            if (!GroupedWallpaperAppBridge.requestSync()) {
                LiveWallpaperRefillScheduler.enqueueTapRefill(context, LiveWallpaperTarget.GROUPED)
            }
            return
        }
        GroupedWallpaperNotification.beginPhotoSwitch(context, forward = false)
        command(context, COMMAND_PREVIOUS_ARTWORK)
    }

    /**
     * Walks the group picker one step; the wallpaper does not move yet.
     *
     * False means there is nothing to pick (a single group, a stale state or the
     * switch lock), so the bar leaves the playing group alone.
     */
    private fun selectGroup(context: Context, delta: Int) {
        GroupedWallpaperNotification.beginGroupSelection(context, delta)
    }

    /**
     * Applies the group the picker selected, exactly once.
     *
     * The target id travels with the command so the app resolves it against the
     * committed groups instead of replaying the intermediate steps.
     */
    private fun confirmGroupSelection(context: Context) {
        val target = GroupedWallpaperNotification.takeGroupSelection(context) ?: return
        command(context, COMMAND_SWITCH_GROUP_TO_PREFIX + target.id)
    }

    /**
     * Locks the group on screen, or opens the page that unlocks it.
     *
     * Locking needs no PIN, so it is applied to the bar at once and persisted in
     * the background. A locked bar has nothing to lock, so its tap opens the
     * group page and asks for the PIN there.
     */
    private fun toggleGroupLock(context: Context) {
        val state = GroupedWallpaperStateFile.read(context)
        // Only the group the lock was set on can be unlocked. When the lock is on
        // another group, the button offers to move the lock to the group actually
        // showing, exactly like the bar's open-lock icon says.
        val currentIsLocked = state?.switchLocked == true && (state.switchLockedGroupId.isEmpty() || state.switchLockedGroupId == state.groupId)
        if (currentIsLocked) {
            GroupedWallpaperAppBridge.requestGroupUnlock(context)
            return
        }
        if (!GroupedWallpaperNotification.beginGroupLock(context)) return
        command(context, COMMAND_LOCK_GROUP)
    }

    private fun command(context: Context, command: String) {
        if (GroupedWallpaperAppBridge.requestCommand(command)) return
        Log.d(TAG, "notification command $command: no listening app, using the background refill")
        LiveWallpaperRefillScheduler.enqueueCommand(context, LiveWallpaperTarget.GROUPED, command)
    }
}
