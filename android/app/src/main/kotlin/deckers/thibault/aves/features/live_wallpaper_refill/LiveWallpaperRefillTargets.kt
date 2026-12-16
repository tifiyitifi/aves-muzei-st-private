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
import android.os.PowerManager
import android.util.Log
import androidx.work.ListenableWorker
import deckers.thibault.aves.features.grouped_wallpaper.GroupedLiveWallpaperService
import deckers.thibault.aves.features.grouped_wallpaper.GroupedWallpaperAppBridge
import deckers.thibault.aves.features.grouped_wallpaper.GroupedWallpaperRenderBus
import deckers.thibault.aves.features.grouped_wallpaper.GroupedWallpaperStateFile
import deckers.thibault.aves.features.muzei_wallpaper.WallpaperAppBridge
import deckers.thibault.aves.features.muzei_wallpaper.WallpaperRenderBus
import kotlinx.coroutines.CancellationException

/**
 * The one place that knows both live wallpapers.
 *
 * The shared worker and engine stay target-agnostic; this object is the
 * composition root that maps a target onto the feature that owns it. Adding a
 * third wallpaper means adding a branch here, not another scheduler.
 */
object LiveWallpaperRefillTargets {
    private const val TAG = "AvesLiveWallpaper"

    /** Whether a grouped automatic run is currently baking or deciding. */
    @Volatile
    private var autoRunInFlight = false

    fun isAutoRunInFlight(): Boolean = autoRunInFlight

    /**
     * Runs one refill for [target].
     *
     * A tap is already being served by the mounted page over the channel;
     * running the worker too would bake the same slot twice. Auto-advance always
     * runs, because the page does not own the interval.
     *
     * A grouped interval only moves surfaces whose current photo has been seen.
     * A boundary that lands while the screen is off defers per already-seen
     * surface, so that surface catches up once when it becomes visible again
     * without replacing a photo nobody has seen.
     */
    suspend fun run(
        context: Context,
        target: LiveWallpaperTarget,
        advance: Boolean,
        advanceLock: Boolean = false,
        command: String? = null,
        catchUp: Boolean = false,
    ): ListenableWorker.Result {
        // A catch-up enqueued from the service replaces the pending delayed
        // boundary under the same unique name; while a grouped auto run is
        // already in flight the service retries instead of cancelling a bake.
        val groupedAuto = advance && command == null && target == LiveWallpaperTarget.GROUPED
        if (groupedAuto) autoRunInFlight = true
        try {
            return runInternal(context, target, advance, advanceLock, command, catchUp)
        } finally {
            if (groupedAuto) autoRunInFlight = false
        }
    }

    private suspend fun runInternal(
        context: Context,
        target: LiveWallpaperTarget,
        advance: Boolean,
        advanceLock: Boolean = false,
        command: String? = null,
        catchUp: Boolean = false,
    ): ListenableWorker.Result {
        // The automatic switch changes the saved group, so the app owns it while
        // one is listening: a second isolate writing the database would leave the
        // page describing the previous group. The scheduled run stays armed; this
        // one is simply served by the app instead.
        if (command == LiveWallpaperRefillScheduler.TRIGGER_COMMAND && target == LiveWallpaperTarget.GROUPED && GroupedWallpaperAppBridge.requestCommand(command)) {
            Log.d(TAG, "switch.route target=${target.id}: the app is listening")
            return ListenableWorker.Result.success()
        }

        // A command must run even when the page is mounted: the page does not
        // own group switching or freezing, and a tap is already being served by
        // the mounted engine over the channel.
        if (!advance && command == null && isAppListening(target)) {
            Log.d(TAG, "refill.skip target=${target.id}: the page is listening")
            return ListenableWorker.Result.success()
        }

        var advanceHome = advance
        var advanceLockSurface = advanceLock
        var split = false
        var seen = SeenFlags()
        if (advance && command == null && target == LiveWallpaperTarget.GROUPED) {
            val state = GroupedWallpaperStateFile.read(context)
            split = state?.lockRangeId?.isNotEmpty() == true
            seen = LiveWallpaperRefillScheduler.readSeen(context, target)
            val due = LiveWallpaperRefillScheduler.readDue(context, target)
            if (catchUp) {
                // The service already chose the visible surfaces that were due;
                // still require the due and seen flags to survive, because a
                // manual step or an interval change clears them.
                advanceHome = advance && due.home && seen.home
                advanceLockSurface = split && advanceLock && due.lock && seen.lock
                if (!advanceHome && !advanceLockSurface) {
                    Log.d(TAG, "refill.skip target=${target.id}: catch-up is no longer due split=$split due=$due seen=$seen")
                    LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
                    return ListenableWorker.Result.success()
                }
                Log.d(TAG, "refill.catchup target=${target.id} home=$advanceHome lock=$advanceLockSurface split=$split due=$due seen=$seen")
            } else {
                val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
                if (!power.isInteractive) {
                    // A sleeping screen consumes no boundary: remember the due per
                    // surface and let the service catch it up once on reveal.
                    val deferred = GroupedAutoAdvancePolicy.deferAtBoundary(split, seen, due)
                    LiveWallpaperRefillScheduler.writeDue(context, target, deferred)
                    Log.d(TAG, "refill.skip target=${target.id}: screen off deferred=$deferred split=$split seen=$seen")
                    LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
                    return ListenableWorker.Result.success()
                }
                val decision = GroupedAutoAdvancePolicy.decide(split, interactive = true, seen = seen)
                advanceHome = decision.home
                advanceLockSurface = decision.lock
                if (!decision.any) {
                    Log.d(TAG, "refill.skip target=${target.id}: no seen surface is due split=$split seen=$seen")
                    LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
                    return ListenableWorker.Result.success()
                }
                Log.d(TAG, "refill.due target=${target.id} split=$split home=${decision.home} lock=${decision.lock} seen=$seen due=$due")
            }
        }

        Log.d(TAG, "refill.start target=${target.id} advance=$advanceHome advanceLock=$advanceLockSurface command=$command")
        return try {
            LiveWallpaperRefillEngine.refill(context, target, advanceHome, advanceLockSurface, command)
            Log.d(TAG, "refill.done target=${target.id} advance=$advanceHome advanceLock=$advanceLockSurface command=$command")
            if (advance && command == null && target == LiveWallpaperTarget.GROUPED) {
                // The visible surface at the end of the bake is the one that saw
                // the new photo. A covered device leaves both unseen, so the
                // next boundary cannot replace a photo nobody looked at.
                val visible = GroupedLiveWallpaperService.wallpaperVisible
                val homeVisible = visible && !GroupedLiveWallpaperService.lockScreenVisible
                val lockVisible = visible && GroupedLiveWallpaperService.lockScreenVisible
                val decision = AdvanceDecision(advanceHome, advanceLockSurface)
                LiveWallpaperRefillScheduler.writeSeen(
                    context,
                    target,
                    GroupedAutoAdvancePolicy.afterAdvance(
                        split = split,
                        decision = decision,
                        homeVisible = homeVisible,
                        lockVisible = lockVisible,
                        seen = seen,
                    ),
                )
                LiveWallpaperRefillScheduler.writeDue(
                    context,
                    target,
                    GroupedAutoAdvancePolicy.clearDue(LiveWallpaperRefillScheduler.readDue(context, target), decision),
                )
            }
            onRefilled(context, target, advance)
            // A headless trigger run only stored the next boundary (arming from
            // inside the run would replace the run itself), so the successor is
            // appended here, after the Dart evaluation is done.
            if (command == LiveWallpaperRefillScheduler.TRIGGER_COMMAND && target == LiveWallpaperTarget.GROUPED) {
                LiveWallpaperRefillScheduler.armStoredAutoSwitch(context, target)
            }
            ListenableWorker.Result.success()
        } catch (e: CancellationException) {
            // WorkManager cancelled the run: propagate instead of reporting a
            // result for work that no longer exists.
            throw e
        } catch (t: Throwable) {
            // Retrying a bake that just failed would spin on the same artwork;
            // the next tap or interval starts a fresh run instead.
            Log.w(TAG, "refill.failed target=${target.id} advance=$advance command=$command", t)
            if (advance) LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
            ListenableWorker.Result.success()
        }
    }

    /** Whether a mounted page serves this target's refill requests. */
    fun isAppListening(target: LiveWallpaperTarget): Boolean = when (target) {
        LiveWallpaperTarget.MUZEI -> WallpaperAppBridge.isRequestHandlerAttached
        // The service and the worker must use the same predicate, or a request
        // can be refused by one and skipped by the other.
        LiveWallpaperTarget.GROUPED -> GroupedWallpaperAppBridge.canServeRequests
    }

    /**
     * Applies a finished run to the wallpaper that is on screen.
     *
     * The renderer reload catches an engine that was recreated while the bake
     * ran; auto-advance then starts the next countdown, because the finished run
     * still owns the unique work name.
     */
    private fun onRefilled(context: Context, target: LiveWallpaperTarget, advance: Boolean) {
        when (target) {
            LiveWallpaperTarget.MUZEI -> {
                WallpaperRenderBus.reload()
                WallpaperAppBridge.notifyStateChanged()
            }

            LiveWallpaperTarget.GROUPED -> GroupedWallpaperRenderBus.reload()
        }
        if (advance) LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
    }
}
