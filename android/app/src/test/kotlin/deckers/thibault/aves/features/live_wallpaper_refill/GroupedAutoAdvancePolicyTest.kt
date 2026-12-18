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

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/**
 * The time gate is pure: a photo that has not been seen is never replaced, a
 * flag only describes the photo it was written for, and the two surfaces of a
 * split group are gated separately.
 */
class GroupedAutoAdvancePolicyTest {
    @Test
    fun `an unseen photo is never advanced`() {
        val decision = GroupedAutoAdvancePolicy.decide(split = true, seen = SeenFlags())

        assertFalse(decision.home)
        assertFalse(decision.lock)
        assertFalse(decision.any)
    }

    @Test
    fun `a split group gates each surface on its own seen flag`() {
        val decision = GroupedAutoAdvancePolicy.decide(split = true, seen = SeenFlags(home = true, lock = false))

        assertTrue(decision.home)
        assertFalse(decision.lock)
    }

    @Test
    fun `a joined group advances on the shared home flag only`() {
        assertTrue(GroupedAutoAdvancePolicy.decide(split = false, seen = SeenFlags(home = true)).home)
        assertFalse(GroupedAutoAdvancePolicy.decide(split = false, seen = SeenFlags(lock = true)).home)
    }

    @Test
    fun `a flag left over from another photo is not carried over`() {
        val bound = GroupedAutoAdvancePolicy.bind(
            SeenFlags(home = true, lock = true, homeEntryId = 7, lockEntryId = 8),
            split = true,
            homeEntryId = 9,
            lockEntryId = 8,
        )

        assertFalse(bound.home)
        assertTrue(bound.lock)
        // The record describes the photos on screen now, seen or not.
        assertEquals(9, bound.homeEntryId)
        assertEquals(8, bound.lockEntryId)
    }

    @Test
    fun `an unknown entry id keeps its flag`() {
        val bound = GroupedAutoAdvancePolicy.bind(SeenFlags(home = true, homeEntryId = 7), split = false, homeEntryId = -1, lockEntryId = -1)

        assertTrue(bound.home)
    }

    @Test
    fun `a joined group has no lock flag of its own`() {
        val bound = GroupedAutoAdvancePolicy.bind(
            SeenFlags(home = true, lock = true, homeEntryId = 1, lockEntryId = 2),
            split = false,
            homeEntryId = 1,
            lockEntryId = 2,
        )

        assertTrue(bound.home)
        assertFalse(bound.lock)
    }

    @Test
    fun `a bake on a sleeping screen never marks the new photo seen`() {
        // The service may still report the wallpaper visible: the power state
        // at the end of the bake wins.
        val updated = GroupedAutoAdvancePolicy.afterBake(
            split = true,
            screenOn = false,
            homeVisible = true,
            lockVisible = true,
            seen = SeenFlags(home = true, lock = true, homeEntryId = 1, lockEntryId = 2),
            homeEntryId = 3,
            lockEntryId = 4,
        )

        assertFalse(updated.home)
        assertFalse(updated.lock)
        assertEquals(3, updated.homeEntryId)
        assertEquals(4, updated.lockEntryId)
    }

    @Test
    fun `a bake the user watches keeps the new photo seen`() {
        val updated = GroupedAutoAdvancePolicy.afterBake(
            split = true,
            screenOn = true,
            homeVisible = true,
            lockVisible = false,
            seen = SeenFlags(homeEntryId = 1, lockEntryId = 2),
            homeEntryId = 3,
            lockEntryId = 4,
        )

        assertTrue(updated.home)
        assertFalse(updated.lock)
    }

    @Test
    fun `a joined group counts either surface for the changed home photo`() {
        val updated = GroupedAutoAdvancePolicy.afterBake(
            split = false,
            screenOn = true,
            homeVisible = false,
            lockVisible = true,
            seen = SeenFlags(homeEntryId = 1),
            homeEntryId = 3,
            lockEntryId = -1,
        )

        assertTrue(updated.home)
    }

    @Test
    fun `re-baking the same photo keeps its seen flag`() {
        val updated = GroupedAutoAdvancePolicy.afterBake(
            split = true,
            screenOn = false,
            homeVisible = false,
            lockVisible = false,
            seen = SeenFlags(home = true, lock = true, homeEntryId = 7, lockEntryId = 8),
            homeEntryId = 7,
            lockEntryId = 8,
        )

        assertTrue(updated.home)
        assertTrue(updated.lock)
    }

    @Test
    fun `one background bake freezes the group until it is seen again`() {
        var seen = SeenFlags(home = true, lock = true, homeEntryId = 1, lockEntryId = 2)
        var homeEntry = 1
        var lockEntry = 2
        var changed = 0
        repeat(10) {
            val decision = GroupedAutoAdvancePolicy.decide(split = true, seen = seen)
            if (decision.any) {
                changed++
                if (decision.home) homeEntry++
                if (decision.lock) lockEntry++
                // Covered by another app: neither surface is visible.
                seen = GroupedAutoAdvancePolicy.afterBake(
                    split = true,
                    screenOn = true,
                    homeVisible = false,
                    lockVisible = false,
                    seen = seen,
                    homeEntryId = homeEntry,
                    lockEntryId = lockEntry,
                )
            }
        }

        // Ten rounds in the background cost exactly one set of bakes, then stop.
        assertEquals(1, changed)
        assertFalse(seen.home)
        assertFalse(seen.lock)

        seen = GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = false, seen = seen)
        assertTrue(GroupedAutoAdvancePolicy.decide(split = true, seen = seen).home)
    }

    @Test
    fun `lock only visibility never marks the home surface in a split group`() {
        var seen = GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = true, seen = SeenFlags(lockEntryId = 2))
        var lockEntry = 2

        assertFalse(seen.home)
        assertTrue(seen.lock)
        repeat(3) {
            val decision = GroupedAutoAdvancePolicy.decide(split = true, seen = seen)
            assertTrue(decision.lock)
            assertFalse(decision.home)
            lockEntry++
            seen = GroupedAutoAdvancePolicy.afterBake(
                split = true,
                screenOn = true,
                homeVisible = false,
                lockVisible = true,
                seen = seen,
                homeEntryId = -1,
                lockEntryId = lockEntry,
            )
            assertTrue(seen.lock)
            assertFalse(seen.home)
        }
    }

    @Test
    fun `unlocking marks both surfaces seen`() {
        val seen = GroupedAutoAdvancePolicy.onUnlock(SeenFlags())

        assertTrue(seen.home)
        assertTrue(seen.lock)
    }
}
