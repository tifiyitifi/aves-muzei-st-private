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
import android.app.WallpaperManager
import android.os.PowerManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.GestureDetector
import android.view.MotionEvent
import android.view.SurfaceHolder
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import deckers.thibault.aves.features.live_wallpaper_refill.GroupedAutoAdvancePolicy
import deckers.thibault.aves.features.live_wallpaper_refill.LiveWallpaperRefillEngine
import deckers.thibault.aves.features.live_wallpaper_refill.LiveWallpaperRefillScheduler
import deckers.thibault.aves.features.live_wallpaper_refill.LiveWallpaperTarget
import net.rbgrn.android.glwallpaperservice.GLWallpaperService
import kotlin.math.abs

/**
 * Live wallpaper entry point of the grouped wallpaper.
 *
 * It renders only baked bitmaps and never touches the database: the Flutter
 * engine picks the image and writes `state.json`, and this service survives the
 * app being killed by drawing the last frame it can read. It is a separate
 * component from Muzei's service, so setting one wallpaper replaces the other and
 * each `isActive` check stays truthful.
 */
class GroupedLiveWallpaperService : GLWallpaperService() {
    companion object {
        private const val TAG = "AvesGroupedWallpaper"

        /** A three-finger tap fires once per gesture, not once per pointer event. */
        private const val THREE_FINGER_TAP_INTERVAL_MS = 500L

        /** Matches the in-app network settle delay before reading the new Wi-Fi. */
        private const val AUTO_SWITCH_NETWORK_SETTLE_MS = 3_000L

        /** Whether the system currently keeps this service alive. */
        @Volatile
        var isRunning = false
            private set

        /**
         * Size of the surface the real engine draws, or null before it attaches.
         *
         * The engine bakes for this size, not for the wallpaper manager's desired
         * size: some launchers report a square canvas there (2340x2340 on MIUI),
         * which would tell a portrait screen that every photo already matches it,
         * so no photo is ever turned and the image fit is judged against a square.
         * The renderer's own surface is the pixels the user actually sees. Kept as
         * one value so a reader never sees a width from one layout and a height
         * from another.
         */
        @Volatile
        var surfaceSize: Pair<Int, Int>? = null
            private set

        /** Records the real surface, so a bake matches what the renderer draws. */
        fun recordSurface(width: Int, height: Int) {
            surfaceSize = width to height
        }

        /**
         * Fraction of the scroll range one home page takes, as last reported by
         * the launcher's `onOffsetsChanged`.
         *
         * `0` means a single-page home screen that never pans, and `-1` means no
         * callback has arrived yet. The engine bakes wider frames only when the
         * launcher can actually pan them.
         */
        @Volatile
        var scrollStep = -1.0
            private set

        /**
         * The launcher's last `xOffset`, or `-1` before the first callback.
         *
         * Kept next to [scrollStep] because a step of zero is not proof on its
         * own: some launchers scroll the wallpaper while reporting no step, and
         * only the offset moving shows that they do.
         */
        @Volatile
        var scrollOffset = -1.0
            private set

        /**
         * Whether the launcher ever moved [scrollOffset] between callbacks.
         *
         * Monotonic: once the wallpaper visibly followed the home pages, this
         * device can pan, whatever it reports as a step.
         */
        @Volatile
        var scrollOffsetMoved = false
            private set

        /** How [recordOffsets] classifies what the launcher is doing. */
        private fun panState(step: Double, moved: Boolean): Int = when {
            step > 0.0 || moved -> 2
            step == 0.0 -> 1
            else -> 0
        }

        /**
         * Records what the launcher reports on every `onOffsetsChanged`.
         *
         * @return whether the panning answer just changed, so the caller asks for
         * one refill: the frame already baked used the earlier answer, and the
         * photo on screen must gain its wide frame, or drop it, now. The first
         * callback counts as a change, because "no step been reported" and "the
         * launcher reports it never pans" are different answers.
         */
        fun recordOffsets(step: Float, offset: Float): Boolean {
            val previous = panState(scrollStep, scrollOffsetMoved)
            if (scrollOffset >= 0.0 && abs(offset - scrollOffset) > 0.001f) scrollOffsetMoved = true
            scrollStep = step.toDouble()
            scrollOffset = offset.toDouble()
            return previous != panState(scrollStep, scrollOffsetMoved)
        }

        /**
         * The home launcher the recorded offsets belong to.
         *
         * The offsets live in a companion object, so they outlive a launcher
         * change: the old launcher's step, or an offset that once moved, would
         * otherwise be read as the new launcher's answer and keep a wide frame
         * nobody pans.
         */
        @Volatile
        private var offsetsLauncher = ""

        /**
         * Records which launcher the offsets describe, dropping them when it
         * changed.
         *
         * @return whether a measurement was dropped, so the caller can log it.
         */
        fun adoptLauncher(packageName: String): Boolean {
            val previous = offsetsLauncher
            offsetsLauncher = packageName
            // The first probe only learns the package: offsets recorded before it
            // are still this launcher's own.
            if (previous.isEmpty() || previous == packageName) return false
            scrollStep = -1.0
            scrollOffset = -1.0
            scrollOffsetMoved = false
            return true
        }

        /** The live instance, so the notification's actions can refresh the bar. */
        @Volatile
        private var instance: GroupedLiveWallpaperService? = null

        /** Re-posts the notification from the state the service is drawing. */
        fun refreshNotification() {
            instance?.updateNotification()
        }

        /**
         * The slot the real engine is drawing, or `-1` when no engine is running.
         *
         * The app asks for this instead of trusting `state.json`: the renderer can
         * promote a slot on its own, and a reload keeps drawing the one it had. It
         * asks the renderer directly ([GroupedWallpaperRenderBus]) because a bar
         * promotion moves the frame without reporting back; the service's cached
         * field is only the fallback for a renderer that has not attached yet.
         */
        val displayedSlot: Int
            get() = GroupedWallpaperRenderBus.displayedSlot().takeIf { it >= 0 } ?: instance?.displayedSlotId ?: -1

        /**
         * The drawn slot and the renderer's state, read as one snapshot.
         *
         * A slot id is only valid inside the generation that produced it, so the
         * app must pair it with the state the renderer holds rather than resolving
         * it against a `state.json` a later bake has written. Null means no real
         * engine is attached.
         */
        val displayedSnapshot: Pair<Int, GroupedWallpaperFileState?>?
            get() = GroupedWallpaperRenderBus.displayedSnapshot()

        /**
         * Whether the real engine is drawing the lock screen, so the effect image
         * on screen is `lock.png` rather than `home.png`.
         *
         * The app asks for it with [displayedSlot] so the view page shows the same
         * effect the wallpaper does.
         */
        @Volatile
        var lockScreenVisible = false
            private set

        /**
         * Whether the wallpaper surface is actually visible.
         *
         * The battery gate uses it: a scheduled advance only bakes while the user
         * can see the wallpaper, so two hours of video do not cost a dozen bakes.
         * Screen-off and another app in front both count as invisible.
         */
        @Volatile
        var wallpaperVisible = false
            private set

        /** Records the visibility the engine reports, for the refill gate. */
        fun recordWallpaperVisible(visible: Boolean) {
            wallpaperVisible = visible
        }

        /**
         * Drops a bar whose service is gone.
         *
         * A service the system or the OEM kills never runs `onDestroy`, so its
         * notification can outlive the wallpaper until the next boot. The app calls
         * this when it attaches the engine and finds this service is no longer the
         * system wallpaper. A live instance is left alone: it owns its bar and
         * clears it on the way out, and a foreground notification cannot be
         * cancelled behind its back anyway.
         */
        fun cancelNotification(context: Context) {
            if (instance != null) return
            GroupedWallpaperNotification.cancel(context)
        }
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "service.create")
        isRunning = true
        instance = this
        // The service is `directBootAware`, so the system can create it before
        // the user unlocks, when credential-encrypted files and preferences are
        // not readable. Only work that is safe in that window runs here; the
        // rest waits for ACTION_USER_UNLOCKED.
        GroupedWallpaperNotification.resetGroupActionsOverride()
        GroupedWallpaperNotification.ensureChannel(this)
        if (canUseCredentialStorage(this)) {
            onStorageReady()
        } else {
            Log.d(TAG, "storage.locked waiting for the user unlock")
            registerUserUnlockedReceiver()
        }
    }

    /**
     * The part of [onCreate] that reads credential-encrypted storage.
     *
     * It runs again after the user unlocks: the renderer's first reload happened
     * while `state.json` was unreadable, so the frame has to be re-read now.
     */
    private fun onStorageReady() {
        if (destroying) return
        // The wallpaper is bound again, so an "it stopped" hint left from an
        // update is stale, and the next loss must be able to hint again.
        GroupedWallpaperRestore.onWallpaperActive(this)
        updateNotification()
        GroupedWallpaperRenderBus.reload()
        // The signals were skipped while locked; a real engine that attached
        // before the unlock still needs them.
        if (realEngines > 0) registerAutoSwitchSignals()
        // The app may already be running: ask it for a frame right away instead
        // of waiting for the next time the page is opened.
        GroupedWallpaperAppBridge.requestSync()
    }

    /** The receiver that resumes [onStorageReady] after the first unlock. */
    private var userUnlockedReceiver: BroadcastReceiver? = null

    /**
     * Waits for the user unlock instead of crashing on credential-encrypted
     * storage.
     *
     * A reboot starts this service before the unlock, so the storage is the one
     * thing it cannot read yet. The receiver is registered on the service, not
     * the engine: the engine may not exist until the wallpaper is visible.
     */
    private fun registerUserUnlockedReceiver() {
        if (userUnlockedReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != Intent.ACTION_USER_UNLOCKED) return
                unregisterUserUnlockedReceiver()
                Log.d(TAG, "storage.unlocked")
                onStorageReady()
            }
        }
        try {
            ContextCompat.registerReceiver(this, receiver, IntentFilter(Intent.ACTION_USER_UNLOCKED), ContextCompat.RECEIVER_NOT_EXPORTED)
            userUnlockedReceiver = receiver
        } catch (t: Throwable) {
            // The next visibility change still asks the renderer to reload, so a
            // missed receiver only costs the immediate refresh.
            Log.w(TAG, "failed to wait for the user unlock", t)
        }
    }

    private fun unregisterUserUnlockedReceiver() {
        val receiver = userUnlockedReceiver ?: return
        userUnlockedReceiver = null
        try {
            unregisterReceiver(receiver)
        } catch (t: Throwable) {
            Log.d(TAG, "user unlock receiver was already unregistered", t)
        }
    }

    override fun onDestroy() {
        Log.d(TAG, "service.destroy")
        // `super.onDestroy()` tears the engines down, and their
        // `onRealEngineDestroyed` would post the bar again after this method
        // cleared it. Nothing may post from here on.
        destroying = true
        isRunning = false
        instance = null
        unregisterUserUnlockedReceiver()
        unregisterAutoSwitchSignals()
        // The measured surface dies with the service; a bake without one falls
        // back to the display size instead of a size from another orientation.
        recordSurface(0, 0)
        // A foreground notification cannot be cancelled directly: drop the
        // foreground state first.
        clearNotification()
        super.onDestroy()
    }

    /**
     * Whether this instance is being destroyed.
     *
     * The wallpaper is gone, so the bar must go with it, including the refresh
     * the engines request on their way out.
     */
    @Volatile
    private var destroying = false

    /**
     * The slot the renderer last reported, used only when no renderer is attached.
     *
     * [displayedSlot] prefers the live renderer; this field keeps the last known
     * slot across an engine swap, when the app still has to describe the frame
     * the service was drawing.
     */
    @Volatile
    private var displayedSlotId = -1

    /** Non-preview engines currently drawing the wallpaper. */
    private var realEngines = 0

    /** Whether this instance holds the foreground-service notification. */
    private var isForeground = false

    /**
     * Content key of the bar this service last posted, and whether it was posted
     * as this service's foreground notification.
     *
     * A frame load asks for a refresh every time, and the bar used to be re-posted
     * even when nothing it shows had changed: hundreds of posts a day, which made
     * MIUI rate-limit the app and then hide its notifications on the lock screen.
     * Only a changed bar, or a change of foreground state, is posted now.
     */
    private var postedKey: String? = null
    private var postedAsForeground = false

    /**
     * The connectivity and clock listeners that re-evaluate the switch rules.
     *
     * They live with the real surface, not the app: the wallpaper service is the
     * one component that is alive whenever the wallpaper can be seen, so a change
     * that happened while the app was closed still gets applied before the next
     * look.
     */
    private var autoSwitchNetworkCallback: ConnectivityManager.NetworkCallback? = null
    private var autoSwitchClockReceiver: BroadcastReceiver? = null
    private val autoSwitchSignalHandler = Handler(Looper.getMainLooper())
    private val autoSwitchNetworkSettle = Runnable { requestAutoSwitchEvaluationNow("network") }

    /**
     * Re-reads `state.json` and refreshes the notification.
     *
     * The service owns the notification: an engine can be recreated by the system
     * at any time, and the preview engine must not cancel the real one's.
     */
    private fun updateNotification() {
        // The wallpaper is going away: whatever the engines report on their way
        // out must not bring the bar back.
        if (destroying) return
        // Before the first unlock there is no readable state to describe, and
        // posting a bar from it would outlive the boot window it cannot fill.
        if (!canUseCredentialStorage(this)) return
        // The renderer owns the frame on screen; its state and slot id travel
        // together so the bar never resolves an id against a newer state (`C1`).
        val snapshot = displayedSnapshot
        val state = snapshot?.second ?: GroupedWallpaperStateFile.read(this)
        // Off means no bar at all, and no foreground service either: the user
        // turned the notification off, so posting a hidden one would still keep
        // the process in the foreground against that choice.
        if (state == null || state.status == GroupedWallpaperFileState.STATUS_DISABLED || !state.notification) {
            // Cheap on every frame: only touch the manager when something is posted.
            if (postedKey != null || isForeground) {
                clearNotification()
            }
            return
        }
        // The bar is one foreground notification, so a surface choice is enforced
        // by dropping the foreground state on the other surface. None selected is
        // the same as the old notification-off switch.
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!GroupedNotificationPolicy.shouldPost(state.notificationOnLockScreen, state.notificationInShade, keyguard.isKeyguardLocked, power.isInteractive)) {
            if (postedKey != null || isForeground) {
                clearNotification()
            }
            return
        }
        val splitLock = GroupedLiveWallpaperService.lockScreenVisible && (state.lock != null || state.lockRangeId.isNotEmpty())
        val displayed = snapshot?.first?.takeIf { it >= 0 } ?: displayedSlot
        // The lock screen describes the decoy. Showing the home title there would
        // leak what the private group is playing, which is the whole point of the
        // split surface.
        val slot = if (splitLock) {
            state.lock
        } else if (displayed >= 0) {
            state.slot(displayed)
        } else {
            state.currentSlot
        }
        val foreground = realEngines > 0
        // The plain bar belongs to a wallpaper the system is showing. During the
        // picker preview, or when an engine outlives a replacement, this service
        // is not it, and a bar there would outlive the wallpaper. The foreground
        // path is exempt: on some devices `wallpaperInfo` lags behind the real
        // switch, and a wrong answer there would keep the bar off the lock screen.
        if (!foreground && !isSystemWallpaper()) {
            if (postedKey != null || isForeground) {
                clearNotification()
            }
            return
        }
        val key = GroupedWallpaperNotification.contentKey(this, state, slot, lock = splitLock)
        if (key == postedKey && foreground == postedAsForeground) return
        // With a real engine attached the bar has to be this service's foreground
        // notification: MIUI hides a silent, non-foreground one on the lock screen.
        if (foreground && promoteToForeground(state, slot, lock = splitLock)) {
            postedKey = key
            postedAsForeground = true
            return
        }
        GroupedWallpaperNotification.update(this, state, slot, lock = splitLock)
        postedKey = key
        postedAsForeground = false
    }

    /** Whether this service is the wallpaper the system is showing. */
    private fun isSystemWallpaper(): Boolean = WallpaperManager.getInstance(this).wallpaperInfo?.serviceName == GroupedLiveWallpaperService::class.java.name

    /** Drops the bar and forgets what was posted, so a re-enable posts again. */
    private fun clearNotification() {
        demoteFromForeground()
        GroupedWallpaperNotification.cancel(this)
        postedKey = null
        postedAsForeground = false
    }

    /**
     * Promotes the bar to a foreground-service notification.
     *
     * Promoting this already-running service is the only form Android 12+ allows:
     * starting a second foreground service from the background is rejected. The
     * notification is `setOnlyAlertOnce`, so promoting it does not beep again.
     */
    private fun promoteToForeground(state: GroupedWallpaperFileState, slot: GroupedWallpaperSlotFile?, lock: Boolean = false): Boolean {
        val notification = GroupedWallpaperNotification.build(this, state, slot, lock = lock) ?: return false
        // `specialUse` is only a known type from Android 14; older releases accept
        // the call without one.
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0
        return try {
            ServiceCompat.startForeground(this, GroupedWallpaperNotification.NOTIFICATION_ID, notification, type)
            if (!isForeground) Log.d(TAG, "notification.foreground=true")
            isForeground = true
            true
        } catch (t: Throwable) {
            // Promotion is only for the lock screen, never a reason to take the
            // wallpaper down: fall back to a normal notification.
            Log.w(TAG, "failed to promote the grouped wallpaper notification", t)
            false
        }
    }

    private fun demoteFromForeground() {
        if (!isForeground) return
        try {
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
            Log.d(TAG, "notification.foreground=false")
        } catch (t: Throwable) {
            Log.w(TAG, "failed to drop the grouped wallpaper foreground notification", t)
        } finally {
            isForeground = false
        }
    }

    private fun onRealEngineCreated() {
        realEngines++
        // The wallpaper service lives as long as the wallpaper is set, so its
        // refill engine should too: a cold start on every tap is most of the
        // delay the user sees when the app is not open.
        LiveWallpaperRefillEngine.holdWarm(true)
        if (realEngines == 1) {
            updateNotification()
            registerAutoSwitchSignals()
        }
    }

    private fun onRealEngineDestroyed() {
        realEngines = (realEngines - 1).coerceAtLeast(0)
        if (realEngines != 0) return
        unregisterAutoSwitchSignals()
        // The last real surface is gone, so nothing can be seen any more: leaving
        // this true would let a scheduled advance bake for a wallpaper the user
        // no longer has.
        recordWallpaperVisible(false)
        LiveWallpaperRefillEngine.holdWarm(false)
        // The bar outlives the engine that drew it: demote, then post it as a
        // normal notification so it does not vanish with the foreground state.
        demoteFromForeground()
        updateNotification()
    }

    /**
     * Watches the two signals a rule can wait for without the app running.
     *
     * A connectivity change is only watched when an enabled rule actually names a
     * network, which the app writes with the schedule. The clock signals cover a
     * window that opened while the device was asleep, and a time/day change that
     * moves every window at once.
     */
    private fun registerAutoSwitchSignals() {
        // A signal that fires before the unlock would read credential-encrypted
        // preferences; the unlock path registers these again.
        if (!canUseCredentialStorage(this)) return
        if (autoSwitchNetworkCallback != null) return
        try {
            val manager = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            if (manager != null) {
                val callback = object : ConnectivityManager.NetworkCallback() {
                    override fun onAvailable(network: android.net.Network) = requestAutoSwitchEvaluation("network")
                    override fun onLost(network: android.net.Network) = requestAutoSwitchEvaluation("network")
                }
                manager.registerDefaultNetworkCallback(callback)
                autoSwitchNetworkCallback = callback
                Log.d(TAG, "switch.signals network=on")
            }
        } catch (t: Throwable) {
            // A missing permission or a ROM that refuses the callback only costs
            // the immediate reaction; the worker still runs at the boundary.
            Log.w(TAG, "failed to watch the network for automatic switches", t)
        }
        try {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) = requestAutoSwitchEvaluation("clock")
            }
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_TIME_CHANGED)
                addAction(Intent.ACTION_TIMEZONE_CHANGED)
                addAction(Intent.ACTION_DATE_CHANGED)
            }
            ContextCompat.registerReceiver(this, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
            autoSwitchClockReceiver = receiver
            Log.d(TAG, "switch.signals clock=on")
        } catch (t: Throwable) {
            Log.w(TAG, "failed to watch the clock for automatic switches", t)
        }
    }

    private fun unregisterAutoSwitchSignals() {
        autoSwitchSignalHandler.removeCallbacks(autoSwitchNetworkSettle)
        autoSwitchNetworkCallback?.let { callback ->
            try {
                (getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager)?.unregisterNetworkCallback(callback)
            } catch (t: Throwable) {
                Log.d(TAG, "the network callback was already unregistered", t)
            }
        }
        autoSwitchNetworkCallback = null
        autoSwitchClockReceiver?.let { receiver ->
            try {
                unregisterReceiver(receiver)
            } catch (t: Throwable) {
                Log.d(TAG, "the clock receiver was already unregistered", t)
            }
        }
        autoSwitchClockReceiver = null
    }

    /**
     * Asks for one rule evaluation from the service side.
     *
     * The app is asked first, because it owns the group list the page displays; a
     * background worker only runs when no app is listening. A network signal is
     * ignored when no rule depends on the network, which is what keeps a phone
     * joining a Wi-Fi from waking the app for nothing.
     */
    private fun requestAutoSwitchEvaluation(reason: String) {
        if (!canUseCredentialStorage(this)) return
        if (reason != "network") {
            requestAutoSwitchEvaluationNow(reason)
            return
        }
        if (!LiveWallpaperRefillScheduler.autoSwitchWatchesNetwork(this, LiveWallpaperTarget.GROUPED)) return
        // Association is not instant: onAvailable can run before the SSID and
        // identity reflect the new network. Debounce like the in-app listener,
        // and re-check the watch flag when the settled run fires.
        autoSwitchSignalHandler.removeCallbacks(autoSwitchNetworkSettle)
        autoSwitchSignalHandler.postDelayed(autoSwitchNetworkSettle, AUTO_SWITCH_NETWORK_SETTLE_MS)
    }

    private fun requestAutoSwitchEvaluationNow(reason: String) {
        if (!canUseCredentialStorage(this)) return
        if (reason == "network" && !LiveWallpaperRefillScheduler.autoSwitchWatchesNetwork(this, LiveWallpaperTarget.GROUPED)) return
        if (GroupedWallpaperAppBridge.requestCommand(LiveWallpaperRefillScheduler.TRIGGER_COMMAND)) {
            Log.d(TAG, "switch.evaluate reason=$reason served=app")
            return
        }
        LiveWallpaperRefillScheduler.enqueueAutoSwitch(this, LiveWallpaperTarget.GROUPED)
        Log.d(TAG, "switch.evaluate reason=$reason served=worker")
    }

    /**
     * Applies a boundary the device slept through.
     *
     * Called when the wallpaper becomes visible: the preview must not change
     * under a glance, but a window that opened while the screen was off is
     * already overdue, and the first look should show its group.
     */
    private fun runDueAutoSwitch() {
        // The armed instant lives in credential-encrypted preferences, which the
        // direct-boot service cannot read before the unlock.
        if (!canUseCredentialStorage(this)) return
        val due = LiveWallpaperRefillScheduler.autoSwitchAt(this, LiveWallpaperTarget.GROUPED)
        if (due <= 0L || due > System.currentTimeMillis()) return
        requestAutoSwitchEvaluation("due")
    }

    private fun onFrameLoaded(displayed: Int) {
        displayedSlotId = displayed
        updateNotification()
    }

    override fun onCreateEngine(): Engine = GroupedEngine()

    inner class GroupedEngine : GLEngine() {
        private lateinit var renderer: GroupedWallpaperRenderer

        /**
         * Decides when a tap is really a double tap.
         *
         * The launcher sends `COMMAND_TAP` for every tap, single ones included, so
         * the command alone cannot tell them apart; the gate fires only when a
         * second signal arrives inside the double-tap window. See
         * [GroupedTapGate].
         */
        private val tapGate = GroupedTapGate(clock = SystemClock::elapsedRealtime)
        private var lastThreeFingerTap = 0L
        private val gestureHandler = Handler(Looper.getMainLooper())

        /** Retries a catch-up while another grouped automatic run is in flight. */
        private val catchUpRetry = Runnable { maybeCatchUpAutoAdvance() }

        /**
         * The launcher reports the scroll step on every frame; it is only
         * interesting when it changes, and logging it every time buried the
         * gesture lines in the last bug report.
         */
        private var lastScrollStep = Float.NaN

        /**
         * The engine draws the same surface for home and lock, so the surface is
         * inferred from the screen broadcasts and the keyguard state.
         */
        private var lockScreenVisible = false

        private val lockScreenReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_USER_PRESENT -> {
                        updateLockScreen(false)
                        // The decoy was just on screen and home is now in view.
                        recordSeen(home = true, lock = true)
                        maybeCatchUpAutoAdvance()
                    }
                    Intent.ACTION_SCREEN_OFF -> {
                        updateLockScreen(true)
                        // A sleeping screen sees nothing and bakes nothing.
                        LiveWallpaperRefillEngine.releaseIfIdle()
                    }
                    Intent.ACTION_SCREEN_ON -> {
                        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                        val locked = keyguard.isKeyguardLocked
                        updateLockScreen(locked)
                        // A glance at the lock screen counts for the decoy; a
                        // device that wakes straight to home counts for home.
                        recordSeen(home = !locked, lock = locked)
                        maybeCatchUpAutoAdvance()
                    }
                }
            }
        }

        private val gestureDetector = GestureDetector(
            this@GroupedLiveWallpaperService,
            object : GestureDetector.SimpleOnGestureListener() {
                override fun onDown(e: MotionEvent): Boolean = true

                override fun onDoubleTap(e: MotionEvent): Boolean {
                    val fired = tapGate.onTapSignal()
                    Log.d(TAG, "tap.signal src=touch fired=$fired dt=${tapGate.lastGapMs}")
                    if (fired) performGesture(threeFinger = false)
                    return true
                }
            },
        )

        override fun onCreate(surfaceHolder: SurfaceHolder) {
            super.onCreate(surfaceHolder)
            registerLockScreenReceiver()
            renderer = GroupedWallpaperRenderer(
                this@GroupedLiveWallpaperService,
                requestRender = { requestRender() },
                onAdvanced = ::notifyAdvance,
                onFrameLoaded = {
                    // Only the engine drawing the real wallpaper reports: a picker
                    // preview paints its own copy of the current slot, and letting
                    // it write here would make the app describe a frame nobody
                    // sees after the picker closes.
                    if (!isPreview) {
                        val displayed = renderer.displayedSlotId()
                        gestureHandler.post { this@GroupedLiveWallpaperService.onFrameLoaded(displayed) }
                    }
                },
                // A picker preview must not answer the app's commands: it would
                // promote a surface nobody sees and swallow the reload the real
                // wallpaper needs.
                attachToBus = !isPreview,
            )
            setEGLContextClientVersion(2)
            setEGLConfigChooser(8, 8, 8, 0, 0, 0)
            setRenderer(renderer)
            renderMode = RENDERMODE_WHEN_DIRTY
            requestRender()
            // The engine may be created while the screen is off, so hand the
            // initial keyguard state to the renderer before the first load.
            renderer.setLockScreenVisible(lockScreenVisible)
            // The frame may be wider than the surface when the scroll effect is
            // on, so the surface shows a window into it and pans with the
            // launcher offset.
            setOffsetNotificationsEnabled(true)
            setTouchEventsEnabled(true)
            Log.d(TAG, "engine.create preview=$isPreview lockScreen=$lockScreenVisible")
            // Only the engine drawing the real wallpaper promotes the bar: a
            // picker preview must not claim the foreground service.
            if (!isPreview) this@GroupedLiveWallpaperService.onRealEngineCreated()
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            // Only the real wallpaper measures the screen: a picker preview has its
            // own, smaller surface and must not narrow every later bake.
            if (!isPreview) recordSurface(width, height)
            requestRender()
        }

        override fun onVisibilityChanged(visible: Boolean) {
            super.onVisibilityChanged(visible)
            if (!isPreview) GroupedLiveWallpaperService.recordWallpaperVisible(visible)
            if (!visible) return
            requestRender()
            // A frame can land while no engine is attached (process restart, a
            // reload lost during an engine swap), so re-check on every show.
            if (::renderer.isInitialized) renderer.requestReload()
            // The first frame already draws the baked state. Nothing is applied
            // on top of it here: a boundary is a moment in time, and catching it
            // up on show would draw one photo and immediately replace it.
            if (!isPreview) {
                recordSeen(home = !lockScreenVisible, lock = lockScreenVisible)
                // A window that opened while the device slept is overdue: this is
                // the moment the user can see it, so the group is checked before
                // the glance ends instead of after the next wake-up.
                runDueAutoSwitch()
                maybeCatchUpAutoAdvance()
            }
        }

        /**
         * Whether the credential-encrypted storage behind this engine is
         * readable.
         *
         * On a reboot the engine attaches before the first unlock: `state.json`,
         * the seen flags, the auto-switch instant and WorkManager all live in CE
         * storage then. Every callback that touches them stops here instead of
         * crashing the wallpaper service.
         */
        private fun storageReady(): Boolean = canUseCredentialStorage(this@GroupedLiveWallpaperService)

        /**
         * Records which surface the user is looking at.
         *
         * A joined group draws the home photo on both surfaces, so either glance
         * marks the one photo as seen. A split group keeps two independent
         * decoys: seeing the lock screen never marks the home photo as seen.
         */
        private fun recordSeen(home: Boolean, lock: Boolean) {
            if (!storageReady()) return
            val split = GroupedWallpaperStateFile.read(this@GroupedLiveWallpaperService)?.lockRangeId?.isNotEmpty() == true
            val seen = LiveWallpaperRefillScheduler.readSeen(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
            val updated = when {
                !split -> seen.copy(home = true)
                home && lock -> GroupedAutoAdvancePolicy.onUnlock(seen)
                lock -> GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = true, seen = seen)
                home -> GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = false, seen = seen)
                else -> seen
            }
            LiveWallpaperRefillScheduler.writeSeen(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED, updated)
            if (updated != seen) {
                // An unseen photo is never replaced on show; its first sighting
                // starts a full interval from now instead of letting a boundary
                // from before the sighting fire shortly after.
                val due = LiveWallpaperRefillScheduler.readDue(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
                if (!due.any) {
                    val interval = LiveWallpaperRefillScheduler.autoAdvanceInterval(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
                    if (interval > 0) {
                        LiveWallpaperRefillScheduler.restartAutoAdvance(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED, interval)
                        Log.d(TAG, "auto.seen target=grouped interval=$interval")
                    }
                }
            }
        }

        /**
         * Catches up a boundary that came due while the screen was off.
         *
         * A sleeping screen defers the boundary instead of consuming it, so the
         * first visible surface whose photo was already seen advances once now
         * and restarts its full interval from the actual change. Unseen photos
         * do not catch up; showing them only marks them seen.
         */
        private fun maybeCatchUpAutoAdvance() {
            gestureHandler.removeCallbacks(catchUpRetry)
            if (isPreview || !storageReady()) return
            val visible = GroupedLiveWallpaperService.wallpaperVisible
            if (!visible) return
            val split = GroupedWallpaperStateFile.read(this@GroupedLiveWallpaperService)?.lockRangeId?.isNotEmpty() == true
            val seen = LiveWallpaperRefillScheduler.readSeen(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
            val due = LiveWallpaperRefillScheduler.readDue(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
            val decision = GroupedAutoAdvancePolicy.catchUp(
                split = split,
                homeVisible = visible && !lockScreenVisible,
                lockVisible = visible && lockScreenVisible,
                seen = seen,
                due = due,
            )
            if (!decision.any) return
            val enqueued = LiveWallpaperRefillScheduler.enqueueCatchUpAutoAdvance(
                this@GroupedLiveWallpaperService,
                LiveWallpaperTarget.GROUPED,
                decision.home,
                decision.lock,
            )
            Log.d(TAG, "auto.catchup.request split=$split home=${decision.home} lock=${decision.lock} visible=$visible lockScreen=$lockScreenVisible enqueued=$enqueued due=$due seen=$seen")
            if (!enqueued) {
                gestureHandler.postDelayed(catchUpRetry, 500L)
            }
        }

        override fun onOffsetsChanged(
            xOffset: Float,
            yOffset: Float,
            xOffsetStep: Float,
            yOffsetStep: Float,
            xPixelOffset: Int,
            yPixelOffset: Int,
        ) {
            super.onOffsetsChanged(xOffset, yOffset, xOffsetStep, yOffsetStep, xPixelOffset, yPixelOffset)
            // The step is how much of the wallpaper's scroll range one page
            // covers: the engine uses it to decide whether a wide frame can pan.
            // A picker preview says nothing about the launcher the wallpaper will
            // live on — it reports its own step, often the single-page `0` — so
            // only the real engine records it. Logged because "the first photos
            // lost the effect" is otherwise untraceable, but only on a change:
            // a launcher reports it on every frame.
            if (lastScrollStep != xOffsetStep) {
                lastScrollStep = xOffsetStep
                Log.d(TAG, "scroll.step step=$xOffsetStep preview=$isPreview")
            }
            if (!isPreview) {
                val panningChanged = GroupedLiveWallpaperService.recordOffsets(xOffsetStep, xOffset)
                if (panningChanged) {
                    Log.d(TAG, "scroll.step refill for the changed panning state")
                    requestRefill()
                }
            }
            if (!::renderer.isInitialized) return
            // Single-page launchers report a zero step and a zero offset; center
            // the artwork instead of pinning it to the left edge. A step of zero
            // must not throw a real offset away: some launchers scroll while
            // reporting no step, and dropping the offset is what made the pan
            // silently stop following the home pages.
            renderer.setOffsetX(if (xOffsetStep > 0f || xOffset > 0f) xOffset else 0.5f)
        }

        override fun onCommand(
            action: String?,
            x: Int,
            y: Int,
            z: Int,
            extras: Bundle?,
            resultRequested: Boolean,
        ): Bundle? {
            if (WallpaperManager.COMMAND_TAP == action) {
                // Only a tap the gesture detector already saw twice acts: a single
                // tap must never change the wallpaper.
                val fired = tapGate.onTapSignal()
                Log.d(TAG, "tap.signal src=command fired=$fired dt=${tapGate.lastGapMs}")
                if (fired) performGesture(threeFinger = false)
            }
            return super.onCommand(action, x, y, z, extras, resultRequested)
        }

        override fun onTouchEvent(event: MotionEvent) {
            super.onTouchEvent(event)
            gestureDetector.onTouchEvent(event)
            if (event.pointerCount == 3) {
                val now = SystemClock.elapsedRealtime()
                if (now - lastThreeFingerTap > THREE_FINGER_TAP_INTERVAL_MS) {
                    lastThreeFingerTap = now
                    performGesture(threeFinger = true)
                }
            }
        }

        private fun performGesture(threeFinger: Boolean) {
            if (!::renderer.isInitialized) return
            // The decoy only advances with time: a double tap or a three-finger
            // tap on the lock screen must not change what the user is hiding,
            // and the bar's group switch is the intended action there.
            val splitLock = GroupedWallpaperStateFile.read(this@GroupedLiveWallpaperService)
                ?.let { it.lock != null || it.lockRangeId.isNotEmpty() } == true
            // Ask the keyguard now instead of trusting the cached broadcast state:
            // a missed ACTION_USER_PRESENT used to swallow every gesture on the
            // home screen until the next screen cycle.
            val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            if (keyguard.isKeyguardLocked && splitLock) {
                Log.d(TAG, "gesture ignored on the split lock surface threeFinger=$threeFinger")
                return
            }
            val action = renderer.actionFor(threeFinger)
            Log.d(TAG, "gesture threeFinger=$threeFinger action=$action")
            when (action) {
                GroupedWallpaperFileState.ACTION_NEXT_ARTWORK -> advance()
                GroupedWallpaperFileState.ACTION_VIEW_ARTWORK -> openViewPage()
                else -> Log.d(TAG, "gesture action ignored action=$action")
            }
        }

        /**
         * Promotes the prefetched slot, then asks someone to bake the freed one.
         *
         * A tap that cannot be served yet is buffered and replayed as soon as a
         * reload uploads a promotable slot, so a burst of double taps keeps
         * advancing instead of stopping after the prefetched queue.
         */
        private fun advance() {
            if (!renderer.canQueueAdvance()) {
                Log.d(TAG, "advance ignored: the wallpaper cannot move")
                return
            }
            if (renderer.promote()) {
                notifyAdvance()
                return
            }
            // The wallpaper may move but the next slot is still baking: keep the
            // tap and ask for the refill that lets `drainPendingAdvance` serve it.
            renderer.enqueueAdvance()
            // Show the wait, so the bar does not keep describing the photo the
            // tap already left.
            GroupedWallpaperNotification.beginPhotoSwitch(this@GroupedLiveWallpaperService, forward = true)
            requestRefill()
        }

        /** Tells a running app about a promotion, or schedules a background run. */
        private fun notifyAdvance() {
            if (::renderer.isInitialized) {
                val displayed = renderer.displayedSlotId()
                gestureHandler.post { this@GroupedLiveWallpaperService.onFrameLoaded(displayed) }
            }
            if (GroupedWallpaperAppBridge.requestSync()) return
            if (!storageReady()) return
            Log.d(TAG, "advance notification: no listening app, using the background refill")
            LiveWallpaperRefillScheduler.enqueueTapRefill(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
        }

        /** Asks for a refill even though no slot was promoted. */
        private fun requestRefill() {
            // Enqueueing starts WorkManager and the refill Flutter engine, both
            // backed by credential-encrypted storage the boot window cannot read.
            if (!storageReady()) return
            if (GroupedWallpaperAppBridge.requestSync()) return
            Log.d(TAG, "refill notification: no listening app, using the background refill")
            LiveWallpaperRefillScheduler.enqueueTapRefill(this@GroupedLiveWallpaperService, LiveWallpaperTarget.GROUPED)
        }

        /** Opens the grouped wallpaper's view page, like Muzei's artwork view. */
        private fun openViewPage() {
            GroupedWallpaperAppBridge.requestView(this@GroupedLiveWallpaperService)
        }

        override fun onDestroy() {
            Log.d(TAG, "engine.destroy")
            gestureHandler.removeCallbacks(catchUpRetry)
            if (!isPreview) {
                try {
                    applicationContext.unregisterReceiver(lockScreenReceiver)
                } catch (e: IllegalArgumentException) {
                    // Already unregistered with the engine.
                    Log.d(TAG, "lock screen receiver was not registered", e)
                }
            }
            if (::renderer.isInitialized) {
                queueEvent { renderer.destroy() }
            }
            if (!isPreview) this@GroupedLiveWallpaperService.onRealEngineDestroyed()
            super.onDestroy()
        }

        private fun registerLockScreenReceiver() {
            val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            lockScreenVisible = keyguard.isKeyguardLocked
            // A picker preview owns a temporary surface and is torn down when the
            // picker closes: letting it register would overwrite the real
            // wallpaper's keyguard state and post the bar from a preview. It still
            // reads the current state, so it is drawn with the effect the lock
            // screen would use.
            if (isPreview) return
            val filter = IntentFilter().apply {
                addAction(Intent.ACTION_USER_PRESENT)
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_SCREEN_ON)
            }
            applicationContext.registerReceiver(lockScreenReceiver, filter)
            GroupedLiveWallpaperService.lockScreenVisible = lockScreenVisible
        }

        private fun updateLockScreen(visible: Boolean) {
            if (lockScreenVisible != visible) {
                lockScreenVisible = visible
                if (::renderer.isInitialized) renderer.setLockScreenVisible(visible)
                GroupedLiveWallpaperService.lockScreenVisible = visible
            }
            if (isPreview) return
            // Locking or unlocking returns the bar to its default button set; the
            // user's switch applies until the keyguard changes.
            GroupedWallpaperNotification.resetGroupActionsOverride()
            // Always ask: with a surface choice the keyguard decides whether the
            // foreground service exists, and `lockScreenVisible` may be unchanged
            // when the same locked state delivers both SCREEN_ON and USER_PRESENT.
            this@GroupedLiveWallpaperService.updateNotification()
        }
    }
}
