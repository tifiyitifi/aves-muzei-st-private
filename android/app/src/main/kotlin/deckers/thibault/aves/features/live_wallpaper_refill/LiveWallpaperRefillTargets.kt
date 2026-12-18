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

    /**
     * Runs one refill for [target].
     *
     * A tap is already being served by the mounted page over the channel;
     * running the worker too would bake the same slot twice. Auto-advance always
     * runs, because the page does not own the interval.
     *
     * A grouped interval only moves surfaces whose current photo has been seen:
     * a photo nobody looked at keeps every later boundary from baking over it.
     */
    suspend fun run(
        context: Context,
        target: LiveWallpaperTarget,
        advance: Boolean,
        advanceLock: Boolean = false,
        command: String? = null,
    ): ListenableWorker.Result = runInternal(context, target, advance, advanceLock, command)

    private suspend fun runInternal(
        context: Context,
        target: LiveWallpaperTarget,
        advance: Boolean,
        advanceLock: Boolean = false,
        command: String? = null,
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
        if (advance && command == null && target == LiveWallpaperTarget.GROUPED) {
            val state = GroupedWallpaperStateFile.read(context)
            val split = state?.lockRangeId?.isNotEmpty() == true
            val seen = GroupedAutoAdvancePolicy.bind(
                LiveWallpaperRefillScheduler.readSeen(context, target),
                split = split,
                homeEntryId = state?.currentSlot?.entryId ?: -1,
                lockEntryId = state?.lock?.entryId ?: -1,
            )
            val decision = GroupedAutoAdvancePolicy.decide(split = split, seen = seen)
            advanceHome = decision.home
            advanceLockSurface = decision.lock
            if (!decision.any) {
                // Every surface shows a photo nobody has looked at yet: skip
                // the bake and let the next grid round check again.
                Log.d(TAG, "refill.skip target=${target.id}: the current photo is unseen split=$split seen=$seen")
                LiveWallpaperRefillScheduler.rescheduleAutoAdvance(context, target)
                return ListenableWorker.Result.success()
            }
            Log.d(TAG, "refill.due target=${target.id} split=$split home=${decision.home} lock=${decision.lock} seen=$seen")
        }

        Log.d(TAG, "refill.start target=${target.id} advance=$advanceHome advanceLock=$advanceLockSurface command=$command")
        return try {
            LiveWallpaperRefillEngine.refill(context, target, advanceHome, advanceLockSurface, command)
            Log.d(TAG, "refill.done target=${target.id} advance=$advanceHome advanceLock=$advanceLockSurface command=$command")
            if (target == LiveWallpaperTarget.GROUPED) {
                recordBakedSeen(context, target)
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
     * Re-evaluates the seen record from the photos a bake left on screen.
     *
     * The entry ids tell which surfaces actually changed, so re-baking the same
     * photo for an effect or a layout keeps its flag. A sleeping screen sees
     * nothing even when the service last reported the wallpaper visible: the
     * power state is read here, at the end of the bake, not trusted from the
     * visibility cache.
     */
    private fun recordBakedSeen(context: Context, target: LiveWallpaperTarget) {
        val state = GroupedWallpaperStateFile.read(context)
        val split = state?.lockRangeId?.isNotEmpty() == true
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val visible = GroupedLiveWallpaperService.wallpaperVisible
        LiveWallpaperRefillScheduler.writeSeen(
            context,
            target,
            GroupedAutoAdvancePolicy.afterBake(
                split = split,
                screenOn = power.isInteractive,
                homeVisible = visible && !GroupedLiveWallpaperService.lockScreenVisible,
                lockVisible = visible && GroupedLiveWallpaperService.lockScreenVisible,
                seen = LiveWallpaperRefillScheduler.readSeen(context, target),
                homeEntryId = state?.currentSlot?.entryId ?: -1,
                lockEntryId = state?.lock?.entryId ?: -1,
            ),
        )
    }

    /**
     * Applies a finished run to the wallpaper that is on screen.
     *
     * The renderer reload catches an engine that was recreated while the bake
     * ran; auto-advance then arms the next grid boundary, because the finished
     * run still owns the unique work name.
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
