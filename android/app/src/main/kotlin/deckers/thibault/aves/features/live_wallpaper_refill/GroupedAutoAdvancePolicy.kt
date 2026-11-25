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
 * The time gate of the grouped wallpaper.
 *
 * The interval is a wall-clock boundary, not visible time: a photo that has not
 * been seen is simply left on screen and the boundary re-arms. When the surfaces
 * are joined the lock screen draws the home photo, so either surface counts as
 * seeing that one photo; a split group has two independent decoys and gates
 * them separately.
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

    /** The surface that just became visible is the one the user has seen. */
    fun onVisible(split: Boolean, lockSurface: Boolean, seen: SeenFlags): SeenFlags =
        if (split && lockSurface) seen.copy(lock = true) else seen.copy(home = true)

    /** Unlocking means the lock screen was just seen and home is now in view. */
    fun onUnlock(seen: SeenFlags): SeenFlags = seen.copy(home = true, lock = true)
}
