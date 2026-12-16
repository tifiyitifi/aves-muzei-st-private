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

/**
 * Whether the current photo on each surface has been seen since it was baked.
 *
 * Persisted by [LiveWallpaperRefillScheduler] because the wallpaper service and
 * the headless worker are separate lifecycles; kept as a value here so the
 * decision is pure and host-testable.
 */
data class SeenFlags(val home: Boolean = false, val lock: Boolean = false)

/** Which surfaces a scheduled boundary may move. */
data class AdvanceDecision(val home: Boolean, val lock: Boolean) {
    val any: Boolean get() = home || lock
}

/**
 * Per-surface boundaries that came due while the screen was off.
 *
 * A boundary is not consumed by a sleeping screen: the surface's catch-up stays
 * pending until the surface is visible again and its already-seen photo can be
 * replaced. Unseen surfaces never carry a due, so waking the phone cannot
 * replace a photo nobody saw.
 */
data class DueFlags(val home: Boolean = false, val lock: Boolean = false) {
    val any: Boolean get() = home || lock
}

/**
 * The time gate of the grouped wallpaper.
 *
 * The interval is a wall-clock boundary, not visible time: a photo that has not
 * been seen is simply left on screen and the boundary re-arms. When the surfaces
 * are joined the lock screen draws the home photo, so either surface counts as
 * seeing that one photo; a split group has two independent decoys and gates
 * them separately. A boundary that lands while the screen is off is remembered
 * per surface and caught up once when that surface is visible again.
 */
internal object GroupedAutoAdvancePolicy {
    /**
     * A covered but interactive device may still bake: that is the one silent
     * change an unseen-later photo earns. A sleeping screen earns none.
     */
    fun decide(split: Boolean, interactive: Boolean, seen: SeenFlags): AdvanceDecision {
        if (!interactive) return AdvanceDecision(false, false)
        return AdvanceDecision(seen.home, split && seen.lock)
    }

    /**
     * After a change, a surface is seen only if the user is looking at it. The
     * flags of surfaces that did not change are left alone.
     */
    fun afterAdvance(
        split: Boolean,
        decision: AdvanceDecision,
        homeVisible: Boolean,
        lockVisible: Boolean,
        seen: SeenFlags,
    ): SeenFlags = SeenFlags(
        home = when {
            !decision.home -> seen.home
            split -> homeVisible
            else -> homeVisible || lockVisible
        },
        lock = if (decision.lock) lockVisible else seen.lock,
    )

    /**
     * A boundary that arrives while the screen is off is deferred, not consumed.
     *
     * Only surfaces whose current photo has already been seen carry the due, so
     * an unseen photo is never replaced the moment the screen comes on. A joined
     * group has one shared photo and one `home` due flag.
     */
    fun deferAtBoundary(split: Boolean, seen: SeenFlags, due: DueFlags): DueFlags = DueFlags(
        home = due.home || seen.home,
        lock = if (split) due.lock || seen.lock else false,
    )

    /**
     * Surfaces whose deferred boundary may catch up now.
     *
     * A catch-up requires both a surviving due and a visible surface whose photo
     * was seen before the screen went off. For a joined group either visible side
     * counts as seeing the shared home photo; a split surface catches up only on
     * its own visibility.
     */
    fun catchUp(
        split: Boolean,
        homeVisible: Boolean,
        lockVisible: Boolean,
        seen: SeenFlags,
        due: DueFlags,
    ): AdvanceDecision {
        if (!split) {
            return AdvanceDecision(
                home = due.home && seen.home && (homeVisible || lockVisible),
                lock = false,
            )
        }
        return AdvanceDecision(
            home = due.home && seen.home && homeVisible,
            lock = due.lock && seen.lock && lockVisible,
        )
    }

    /** Drops the due flags of the surfaces this decision has just advanced. */
    fun clearDue(due: DueFlags, decision: AdvanceDecision): DueFlags = DueFlags(
        home = due.home && !decision.home,
        lock = due.lock && !decision.lock,
    )

    /** The surface that just became visible is the one the user has seen. */
    fun onVisible(split: Boolean, lockSurface: Boolean, seen: SeenFlags): SeenFlags =
        if (split && lockSurface) seen.copy(lock = true) else seen.copy(home = true)

    /** Unlocking means the lock screen was just seen and home is now in view. */
    fun onUnlock(seen: SeenFlags): SeenFlags = seen.copy(home = true, lock = true)
}
