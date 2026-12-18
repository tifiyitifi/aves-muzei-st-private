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
 * Each flag names the photo it belongs to: [homeEntryId] and [lockEntryId] are
 * the entry ids on screen when the flag was written, so a flag left over from a
 * manual step or a group switch is dropped instead of marking a new photo seen.
 * Persisted by [LiveWallpaperRefillScheduler] because the wallpaper service and
 * the headless worker are separate lifecycles; kept as a value here so the
 * decision is pure and host-testable.
 */
data class SeenFlags(
    val home: Boolean = false,
    val lock: Boolean = false,
    /** The home photo's entry id this record describes, or -1 when unknown. */
    val homeEntryId: Int = -1,
    val lockEntryId: Int = -1,
)

/** Which surfaces a scheduled boundary may move. */
data class AdvanceDecision(val home: Boolean, val lock: Boolean) {
    val any: Boolean get() = home || lock
}

/**
 * The time gate of the grouped wallpaper.
 *
 * The interval is a wall-clock grid, not visible time: every boundary checks
 * whether each surface's photo has been seen, changes it when it has, and
 * leaves it alone (no bake) while it has not. A sleeping screen changes the
 * photo at the first boundary like any other, because the old photo was seen;
 * the new one then blocks every later round until somebody looks at it. That
 * is the battery rule: a long sleep costs one bake, not one per missed round.
 * When the surfaces are joined the lock screen draws the home photo, so either
 * surface counts as seeing that one photo; a split group has two independent
 * decoys and gates them separately.
 */
internal object GroupedAutoAdvancePolicy {
    /**
     * Keeps only the flags that still describe the photos on screen.
     *
     * The current ids are recorded even when a flag is dropped: the record then
     * says "this photo has not been seen yet", which is what the next boundary
     * and the next show need. An unknown id (-1, no photo yet) leaves its flag
     * alone rather than dropping it.
     */
    fun bind(seen: SeenFlags, split: Boolean, homeEntryId: Int, lockEntryId: Int): SeenFlags = SeenFlags(
        home = seen.home && !(homeEntryId > 0 && seen.homeEntryId != homeEntryId),
        lock = split && seen.lock && !(lockEntryId > 0 && seen.lockEntryId != lockEntryId),
        homeEntryId = homeEntryId,
        lockEntryId = lockEntryId,
    )

    /** A boundary moves only a surface whose current photo has been seen. */
    fun decide(split: Boolean, seen: SeenFlags): AdvanceDecision = AdvanceDecision(
        home = seen.home,
        lock = split && seen.lock,
    )

    /**
     * Re-evaluates the seen flags after a bake from the photos it now shows.
     *
     * A surface whose entry did not change keeps its flag: re-baking the same
     * photo for an effect or a layout must not make it unseen again. A surface
     * whose entry changed is seen only if the user is looking at it; [screenOn]
     * is the power state at the end of the bake, because a sleeping screen sees
     * nothing whatever the wallpaper service last reported. The new ids are
     * recorded so the next boundary can tell a carried flag from a fresh photo.
     */
    fun afterBake(
        split: Boolean,
        screenOn: Boolean,
        homeVisible: Boolean,
        lockVisible: Boolean,
        seen: SeenFlags,
        homeEntryId: Int,
        lockEntryId: Int,
    ): SeenFlags {
        val homeShown = screenOn && homeVisible
        val lockShown = screenOn && lockVisible
        val homeChanged = homeEntryId > 0 && homeEntryId != seen.homeEntryId
        val lockChanged = split && lockEntryId > 0 && lockEntryId != seen.lockEntryId
        return SeenFlags(
            home = when {
                !homeChanged -> seen.home
                // A joined group draws the one photo on both surfaces.
                split -> homeShown
                else -> homeShown || lockShown
            },
            lock = if (lockChanged) lockShown else seen.lock,
            homeEntryId = homeEntryId,
            lockEntryId = lockEntryId,
        )
    }

    /** The surface that just became visible is the one the user has seen. */
    fun onVisible(split: Boolean, lockSurface: Boolean, seen: SeenFlags): SeenFlags =
        if (split && lockSurface) seen.copy(lock = true) else seen.copy(home = true)

    /** Unlocking means the lock screen was just seen and home is now in view. */
    fun onUnlock(seen: SeenFlags): SeenFlags = seen.copy(home = true, lock = true)
}
