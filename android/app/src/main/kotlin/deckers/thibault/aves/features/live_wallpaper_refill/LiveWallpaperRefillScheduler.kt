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

package deckers.thibault.aves.features.live_wallpaper_refill

import android.content.Context
import android.util.Log
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import java.util.concurrent.TimeUnit

/**
 * Schedules the headless refill runs of both live wallpapers.
 *
 * Both bake in Dart, so without a worker a tap or an interval would only be
 * served while the app process is alive. WorkManager (not an alarm) because the
 * work is deferrable and must survive reboots; auto-advance is a chain of
 * one-time runs instead of periodic work so long intervals stay exact.
 *
 * Every entry point takes a [LiveWallpaperTarget], so one scheduler keeps the two
 * wallpapers apart: unique work names, callback prefs and intervals are per
 * target, and only the engine boot is shared.
 */
object LiveWallpaperRefillScheduler {
    private const val TAG = "AvesLiveWallpaper"

    /** The channel the app registers the callback on and the worker boots. */
    const val CHANNEL = "deckers.thibault/aves/live_wallpaper_refill"

    /** Shared with [LiveWallpaperRefillWorker] and `FlutterUtils.initFlutterEngine`. */
    const val SHARED_PREFERENCES_KEY = "live_wallpaper_refill_service"
    const val PREF_CALLBACK_HANDLE_KEY = "callback_handle"

    private const val PREF_AUTO_INTERVAL_PREFIX = "auto_interval_seconds_"

    private const val PREF_SEEN_HOME_PREFIX = "auto_seen_home_"
    private const val PREF_SEEN_LOCK_PREFIX = "auto_seen_lock_"

    private const val PREF_DUE_HOME_PREFIX = "auto_due_home_"
    private const val PREF_DUE_LOCK_PREFIX = "auto_due_lock_"

    /**
     * The command the automatic-switch worker sends to the Dart entrypoint.
     *
     * It is not a notification action: the bar never posts it. The name matches
     * `GroupedWallpaperCommand.applyAutoSwitch` on the Dart side.
     */
    const val TRIGGER_COMMAND = "applyAutoSwitch"

    private const val PREF_AUTO_SWITCH_AT_PREFIX = "auto_switch_at_"
    private const val PREF_AUTO_SWITCH_NETWORK_PREFIX = "auto_switch_network_"

    private fun tapWorkName(target: LiveWallpaperTarget) = "live_wallpaper_${target.id}_tap_refill"

    private fun autoWorkName(target: LiveWallpaperTarget) = "live_wallpaper_${target.id}_auto_advance"

    private fun commandWorkName(target: LiveWallpaperTarget) = "live_wallpaper_${target.id}_command"

    private fun autoSwitchWorkName(target: LiveWallpaperTarget) = "live_wallpaper_${target.id}_auto_switch"

    private fun autoSwitchNowWorkName(target: LiveWallpaperTarget) = "live_wallpaper_${target.id}_auto_switch_now"

    private fun autoSwitchAtKey(target: LiveWallpaperTarget) = "$PREF_AUTO_SWITCH_AT_PREFIX${target.id}"

    private fun autoSwitchNetworkKey(target: LiveWallpaperTarget) = "$PREF_AUTO_SWITCH_NETWORK_PREFIX${target.id}"

    private fun intervalKey(target: LiveWallpaperTarget) = "$PREF_AUTO_INTERVAL_PREFIX${target.id}"

    private fun seenHomeKey(target: LiveWallpaperTarget) = "$PREF_SEEN_HOME_PREFIX${target.id}"

    private fun seenLockKey(target: LiveWallpaperTarget) = "$PREF_SEEN_LOCK_PREFIX${target.id}"

    private fun dueHomeKey(target: LiveWallpaperTarget) = "$PREF_DUE_HOME_PREFIX${target.id}"

    private fun dueLockKey(target: LiveWallpaperTarget) = "$PREF_DUE_LOCK_PREFIX${target.id}"

    /**
     * Bounds shared with Dart's `WallpaperAdvanceInterval`.
     *
     * `0` is off. The minimum keeps a WorkManager chain from re-arming
     * back-to-back; the maximum is 30 days, the longest custom value the app
     * offers. Clamping here means a bad saved value can never schedule work in
     * the far future or in a tight loop.
     */
    object AutoAdvanceInterval {
        const val MIN_SECONDS = 3
        const val MAX_SECONDS = 30 * 24 * 60 * 60

        fun clamp(seconds: Int): Int =
            if (seconds <= 0) 0 else seconds.coerceIn(MIN_SECONDS, MAX_SECONDS)
    }

    /** Persists the `vm:entry-point` callback handle the worker boots. */
    fun registerCallback(context: Context, callbackHandle: Long) {
        context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
            .edit()
            .putLong(PREF_CALLBACK_HANDLE_KEY, callbackHandle)
            .apply()
        Log.d(TAG, "refill.callback registered=${callbackHandle != 0L}")
    }

    /**
     * Starts one refill after a wallpaper tap that no running app could serve.
     *
     * `APPEND_OR_REPLACE` serializes bursts: a second tap waits for the running
     * bake instead of cancelling it, because the renderer replays its buffered
     * taps one per refill. [ensure] is used by the recovery path (a tap found no
     * prefetched slot), where a single pending run is enough and `KEEP` avoids
     * stacking one work per tap.
     *
     * Deliberately not expedited: on Android 12+ that runs the work as a
     * foreground service, which requires `getForegroundInfo()` and a
     * notification for a two-second bake. The user just tapped the wallpaper, so
     * a plain job still runs right away.
     */
    fun enqueueTapRefill(context: Context, target: LiveWallpaperTarget, ensure: Boolean = false) {
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to false,
                ),
            )
            .build()
        val policy = if (ensure) ExistingWorkPolicy.KEEP else ExistingWorkPolicy.APPEND_OR_REPLACE
        WorkManager.getInstance(context).enqueueUniqueWork(tapWorkName(target), policy, request)
        Log.d(TAG, "refill.enqueue target=${target.id} ensure=$ensure")
    }

    /**
     * Runs a notification command even when no app is alive.
     *
     * Commands change the saved group or the freeze flag, so they are queued
     * (`APPEND_OR_REPLACE`) instead of replaced: "next group" followed by "freeze"
     * must keep that order.
     */
    fun enqueueCommand(context: Context, target: LiveWallpaperTarget, command: String) {
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to false,
                    LiveWallpaperRefillWorker.KEY_COMMAND to command,
                ),
            )
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(commandWorkName(target), ExistingWorkPolicy.APPEND_OR_REPLACE, request)
        Log.d(TAG, "refill.command target=${target.id} command=$command")
    }

    /**
     * Replaces the "seen" flags of both surfaces.
     *
     * These flags gate a scheduled advance: a photo that has never been seen is
     * left alone. They live in preferences rather than process memory because
     * the service and the headless worker have separate lifecycles.
     */
    fun writeSeen(context: Context, target: LiveWallpaperTarget, seen: SeenFlags) {
        context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(seenHomeKey(target), seen.home)
            .putBoolean(seenLockKey(target), seen.lock)
            .apply()
    }

    fun readSeen(context: Context, target: LiveWallpaperTarget): SeenFlags {
        val prefs = context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
        return SeenFlags(
            home = prefs.getBoolean(seenHomeKey(target), false),
            lock = prefs.getBoolean(seenLockKey(target), false),
        )
    }

    /** Records the per-surface boundaries deferred while the screen was off. */
    fun writeDue(context: Context, target: LiveWallpaperTarget, due: DueFlags) {
        context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(dueHomeKey(target), due.home)
            .putBoolean(dueLockKey(target), due.lock)
            .apply()
    }

    fun readDue(context: Context, target: LiveWallpaperTarget): DueFlags {
        val prefs = context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
        return DueFlags(
            home = prefs.getBoolean(dueHomeKey(target), false),
            lock = prefs.getBoolean(dueLockKey(target), false),
        )
    }

    /**
     * Applies the interval chosen in the app; `0` disables auto-advance.
     *
     * Reopening the page must not restart the countdown, so an unchanged
     * interval keeps the pending run (`KEEP`) while a changed one replaces it.
     */
    fun scheduleAutoAdvance(context: Context, target: LiveWallpaperTarget, seconds: Int) {
        val clamped = AutoAdvanceInterval.clamp(seconds)
        val prefs = context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
        val key = intervalKey(target)
        val previous = prefs.getInt(key, 0)
        val manager = WorkManager.getInstance(context)
        if (clamped <= 0) {
            // Turning the interval off forgets whether the current photos were
            // seen: re-enabling starts from photos that must be looked at again.
            prefs.edit()
                .putInt(key, 0)
                .remove(seenHomeKey(target))
                .remove(seenLockKey(target))
                .remove(dueHomeKey(target))
                .remove(dueLockKey(target))
                .apply()
            manager.cancelUniqueWork(autoWorkName(target))
            Log.d(TAG, "auto.schedule target=${target.id} off")
            return
        }
        val editor = prefs.edit().putInt(key, clamped)
        if (previous != clamped) {
            // A new interval starts a new cycle; a pending catch-up from the
            // previous setting must not fire on top of it.
            editor.remove(dueHomeKey(target)).remove(dueLockKey(target))
        }
        editor.apply()
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to true,
                ),
            )
            .setInitialDelay(clamped.toLong(), TimeUnit.SECONDS)
            .build()
        val policy = if (previous == clamped) ExistingWorkPolicy.KEEP else ExistingWorkPolicy.REPLACE
        manager.enqueueUniqueWork(autoWorkName(target), policy, request)
        Log.d(TAG, "auto.schedule target=${target.id} seconds=$clamped previous=$previous")
    }

    /**
     * Starts a fresh countdown after the user stepped previous/next by hand.
     *
     * Unlike [scheduleAutoAdvance], an unchanged interval is replaced: the step
     * is the user changing the wallpaper now, so the next automatic change must
     * be a full interval away instead of firing right after it.
     */
    fun restartAutoAdvance(context: Context, target: LiveWallpaperTarget, seconds: Int) {
        val clamped = AutoAdvanceInterval.clamp(seconds)
        val prefs = context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
        val key = intervalKey(target)
        if (clamped <= 0) {
            prefs.edit()
                .putInt(key, 0)
                .remove(dueHomeKey(target))
                .remove(dueLockKey(target))
                .apply()
            WorkManager.getInstance(context).cancelUniqueWork(autoWorkName(target))
            Log.d(TAG, "auto.restart target=${target.id} off")
            return
        }
        // A manual step or a new interval replaces the photo's cycle, so a
        // deferred boundary from the old photo is no longer due.
        prefs.edit()
            .putInt(key, clamped)
            .remove(dueHomeKey(target))
            .remove(dueLockKey(target))
            .apply()
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to true,
                ),
            )
            .setInitialDelay(clamped.toLong(), TimeUnit.SECONDS)
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(autoWorkName(target), ExistingWorkPolicy.REPLACE, request)
        Log.d(TAG, "auto.restart target=${target.id} seconds=$clamped")
    }

    /**
     * Runs a deferred grouped boundary immediately when its surface is visible.
     *
     * The request replaces any pending delayed boundary under the same unique
     * name, so the catch-up fires once and its completion re-arms a full
     * interval from the actual change. Returns false while another grouped auto
     * run is in flight; the caller retries then instead of cancelling a bake.
     */
    fun enqueueCatchUpAutoAdvance(context: Context, target: LiveWallpaperTarget, advanceHome: Boolean, advanceLock: Boolean): Boolean {
        if (LiveWallpaperRefillTargets.isAutoRunInFlight()) return false
        if (!advanceHome && !advanceLock) return true
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to advanceHome,
                    LiveWallpaperRefillWorker.KEY_ADVANCE_LOCK to advanceLock,
                    LiveWallpaperRefillWorker.KEY_CATCH_UP to true,
                ),
            )
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(autoWorkName(target), ExistingWorkPolicy.REPLACE, request)
        Log.d(TAG, "auto.catchup target=${target.id} home=$advanceHome lock=$advanceLock")
        return true
    }

    /**
     * Starts the next countdown after a run.
     *
     * The finished run still owns the unique name, so this appends rather than
     * inserts; `KEEP` would see the running work and drop the next interval.
     */
    fun rescheduleAutoAdvance(context: Context, target: LiveWallpaperTarget) {
        val seconds = autoAdvanceInterval(context, target)
        if (seconds <= 0) return
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to true,
                ),
            )
            .setInitialDelay(seconds.toLong(), TimeUnit.SECONDS)
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(autoWorkName(target), ExistingWorkPolicy.APPEND_OR_REPLACE, request)
        Log.d(TAG, "auto.reschedule target=${target.id} seconds=$seconds")
    }

    /** The interval currently scheduled for [target], or 0 when it is off. */
    fun autoAdvanceInterval(context: Context, target: LiveWallpaperTarget): Int =
        AutoAdvanceInterval.clamp(
            context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
                .getInt(intervalKey(target), 0),
        )

    /**
     * Schedules the next automatic group switch.
     *
     * Dart owns the rules and computes the instant; this only carries it to the
     * worker. `null` cancels the pending run, which is what an install with no
     * clock-driven rule ends up asking for.
     *
     * The value is stored in preferences as well as in WorkManager because the
     * wallpaper service checks it directly when the screen comes back: a dozing
     * device may run the work late, and the group should be right the moment the
     * user looks. [watchNetwork] tells the service whether a connectivity change
     * is worth the same evaluation.
     */
    fun scheduleAutoSwitch(context: Context, target: LiveWallpaperTarget, atMillis: Long?, watchNetwork: Boolean, arm: Boolean = true) {
        val prefs = context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(autoSwitchNetworkKey(target), watchNetwork)
            .apply()
        if (atMillis == null) {
            prefs.edit().remove(autoSwitchAtKey(target)).apply()
        } else {
            prefs.edit().putLong(autoSwitchAtKey(target), atMillis).apply()
        }
        // A headless evaluation is the running work itself: it only records the
        // value, and the worker arms it once the run returns.
        if (!arm) {
            Log.d(TAG, "switch.schedule target=${target.id} stored only at=$atMillis")
            return
        }
        val manager = WorkManager.getInstance(context)
        if (atMillis == null) {
            manager.cancelUniqueWork(autoSwitchWorkName(target))
            Log.d(TAG, "switch.schedule target=${target.id} off")
            return
        }
        val delay = (atMillis - System.currentTimeMillis()).coerceAtLeast(0L)
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to false,
                    LiveWallpaperRefillWorker.KEY_COMMAND to TRIGGER_COMMAND,
                ),
            )
            .setInitialDelay(delay, TimeUnit.MILLISECONDS)
            .build()
        manager.enqueueUniqueWork(autoSwitchWorkName(target), ExistingWorkPolicy.REPLACE, request)
        Log.d(TAG, "switch.schedule target=${target.id} in=${delay}ms watchNetwork=$watchNetwork")
    }

    /**
     * Arms the boundary the last headless run recorded.
     *
     * Called by the worker after a trigger run: `REPLACE` here would cancel the
     * work that is finishing, so the successor is appended to the same chain.
     * Only one successor is appended per run.
     */
    fun armStoredAutoSwitch(context: Context, target: LiveWallpaperTarget) {
        val atMillis = autoSwitchAt(context, target)
        val manager = WorkManager.getInstance(context)
        if (atMillis <= 0L) {
            manager.cancelUniqueWork(autoSwitchWorkName(target))
            Log.d(TAG, "switch.arm target=${target.id} off")
            return
        }
        val delay = (atMillis - System.currentTimeMillis()).coerceAtLeast(0L)
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to false,
                    LiveWallpaperRefillWorker.KEY_COMMAND to TRIGGER_COMMAND,
                ),
            )
            .setInitialDelay(delay, TimeUnit.MILLISECONDS)
            .build()
        manager.enqueueUniqueWork(autoSwitchWorkName(target), ExistingWorkPolicy.APPEND_OR_REPLACE, request)
        Log.d(TAG, "switch.arm target=${target.id} in=${delay}ms")
    }

    /** The instant the next automatic switch is due, or 0 when none is armed. */
    fun autoSwitchAt(context: Context, target: LiveWallpaperTarget): Long =
        context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
            .getLong(autoSwitchAtKey(target), 0L)

    /** Whether a connectivity change can change a rule's outcome. */
    fun autoSwitchWatchesNetwork(context: Context, target: LiveWallpaperTarget): Boolean =
        context.getSharedPreferences(SHARED_PREFERENCES_KEY, Context.MODE_PRIVATE)
            .getBoolean(autoSwitchNetworkKey(target), false)

    /** Queues one automatic-switch evaluation outside the clock schedule. */
    fun enqueueAutoSwitch(context: Context, target: LiveWallpaperTarget) {
        val request = OneTimeWorkRequestBuilder<LiveWallpaperRefillWorker>()
            .setInputData(
                workDataOf(
                    LiveWallpaperRefillWorker.KEY_TARGET to target.id,
                    LiveWallpaperRefillWorker.KEY_ADVANCE to false,
                    LiveWallpaperRefillWorker.KEY_COMMAND to TRIGGER_COMMAND,
                ),
            )
            .build()
        // `KEEP` because several signals (a network change, an unlock, a time
        // change) often arrive together; one pending run is enough. The name is
        // separate from the clock schedule so this run cannot cancel the boundary
        // that is still armed.
        WorkManager.getInstance(context).enqueueUniqueWork(autoSwitchNowWorkName(target), ExistingWorkPolicy.KEEP, request)
        Log.d(TAG, "switch.enqueue target=${target.id}")
    }
}
