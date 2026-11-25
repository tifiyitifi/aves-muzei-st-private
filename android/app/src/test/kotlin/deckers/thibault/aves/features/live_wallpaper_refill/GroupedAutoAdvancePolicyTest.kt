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
 * The time gate is pure: a photo that has not been seen is never replaced, and
 * the two surfaces of a split group are gated separately.
 */
class GroupedAutoAdvancePolicyTest {
    @Test
    fun `an unseen photo is never advanced`() {
        val decision = GroupedAutoAdvancePolicy.decide(split = true, interactive = true, seen = SeenFlags())

        assertFalse(decision.home)
        assertFalse(decision.lock)
        assertFalse(decision.any)
    }

    @Test
    fun `a screen off boundary changes nothing and keeps the seen flags`() {
        val seen = SeenFlags(home = true, lock = true)
        val decision = GroupedAutoAdvancePolicy.decide(split = true, interactive = false, seen = seen)

        assertFalse(decision.any)
        assertEquals(seen, GroupedAutoAdvancePolicy.afterAdvance(split = true, decision = decision, homeVisible = false, lockVisible = false, seen = seen))
    }

    @Test
    fun `a split group gates each surface on its own seen flag`() {
        val seen = SeenFlags(home = true, lock = false)
        val decision = GroupedAutoAdvancePolicy.decide(split = true, interactive = true, seen = seen)

        assertTrue(decision.home)
        assertFalse(decision.lock)
        // Only the home surface changed; the unseen decoy keeps its flag.
        assertEquals(
            SeenFlags(home = false, lock = false),
            GroupedAutoAdvancePolicy.afterAdvance(split = true, decision = decision, homeVisible = false, lockVisible = false, seen = seen),
        )
    }

    @Test
    fun `a joined group counts either surface as seeing the shared photo`() {
        val decision = GroupedAutoAdvancePolicy.decide(split = false, interactive = true, seen = SeenFlags(home = true))

        assertTrue(decision.home)
        assertFalse(decision.lock)
        // The lock screen draws the home photo, so seeing it there keeps it seen.
        assertEquals(
            SeenFlags(home = true),
            GroupedAutoAdvancePolicy.afterAdvance(split = false, decision = decision, homeVisible = false, lockVisible = true, seen = SeenFlags(home = true)),
        )
    }

    @Test
    fun `one background change freezes the surface until it is seen again`() {
        var seen = SeenFlags(home = true, lock = true)
        var changed = 0
        repeat(10) {
            val decision = GroupedAutoAdvancePolicy.decide(split = true, interactive = true, seen = seen)
            if (decision.any) {
                changed++
                // Covered by another app: neither surface is visible.
                seen = GroupedAutoAdvancePolicy.afterAdvance(split = true, decision = decision, homeVisible = false, lockVisible = false, seen = seen)
            }
        }

        // Ten cycles behind an app cost exactly one set of bakes, then stop.
        assertEquals(1, changed)
        assertFalse(seen.home)
        assertFalse(seen.lock)

        seen = GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = false, seen = seen)
        assertTrue(GroupedAutoAdvancePolicy.decide(split = true, interactive = true, seen = seen).home)
    }

    @Test
    fun `lock only visibility never marks the home surface in a split group`() {
        var seen = GroupedAutoAdvancePolicy.onVisible(split = true, lockSurface = true, seen = SeenFlags())

        assertFalse(seen.home)
        assertTrue(seen.lock)
        repeat(3) {
            val decision = GroupedAutoAdvancePolicy.decide(split = true, interactive = true, seen = seen)
            assertTrue(decision.lock)
            assertFalse(decision.home)
            seen = GroupedAutoAdvancePolicy.afterAdvance(split = true, decision = decision, homeVisible = false, lockVisible = true, seen = seen)
            assertTrue(seen.lock)
            assertFalse(seen.home)
        }

        // Unlocking returns to the home surface and the lock was just seen.
        seen = GroupedAutoAdvancePolicy.onUnlock(seen)
        assertTrue(seen.home)
        assertTrue(seen.lock)
    }
}
