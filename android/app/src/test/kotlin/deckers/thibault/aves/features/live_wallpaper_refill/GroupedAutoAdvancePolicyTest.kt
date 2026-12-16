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

    @Test
    fun `a screen off boundary defers only seen surfaces`() {
        val due = GroupedAutoAdvancePolicy.deferAtBoundary(
            split = true,
            seen = SeenFlags(home = true, lock = false),
            due = DueFlags(),
        )

        assertEquals(DueFlags(home = true, lock = false), due)
        assertEquals(
            DueFlags(),
            GroupedAutoAdvancePolicy.deferAtBoundary(split = true, seen = SeenFlags(), due = DueFlags()),
        )
    }

    @Test
    fun `a joined group defers its shared home photo only`() {
        val due = GroupedAutoAdvancePolicy.deferAtBoundary(
            split = false,
            seen = SeenFlags(home = false, lock = true),
            due = DueFlags(),
        )

        assertEquals(DueFlags(home = false, lock = false), due)
        assertEquals(
            DueFlags(home = true, lock = false),
            GroupedAutoAdvancePolicy.deferAtBoundary(split = false, seen = SeenFlags(home = true), due = DueFlags()),
        )
    }

    @Test
    fun `a deferred boundary catches up once the surface is visible`() {
        val seen = SeenFlags(home = true, lock = true)
        val due = DueFlags(home = true, lock = true)

        assertEquals(
            AdvanceDecision(home = false, lock = false),
            GroupedAutoAdvancePolicy.catchUp(split = true, homeVisible = false, lockVisible = false, seen = seen, due = due),
        )
        assertEquals(
            AdvanceDecision(home = true, lock = false),
            GroupedAutoAdvancePolicy.catchUp(split = true, homeVisible = true, lockVisible = false, seen = seen, due = due),
        )
        assertEquals(
            AdvanceDecision(home = false, lock = true),
            GroupedAutoAdvancePolicy.catchUp(split = true, homeVisible = false, lockVisible = true, seen = seen, due = due),
        )
    }

    @Test
    fun `a joined group catches up its shared photo on either visible side`() {
        val seen = SeenFlags(home = true)
        val due = DueFlags(home = true)

        assertEquals(
            AdvanceDecision(home = true, lock = false),
            GroupedAutoAdvancePolicy.catchUp(split = false, homeVisible = false, lockVisible = true, seen = seen, due = due),
        )
        assertEquals(
            AdvanceDecision(home = true, lock = false),
            GroupedAutoAdvancePolicy.catchUp(split = false, homeVisible = true, lockVisible = false, seen = seen, due = due),
        )
    }

    @Test
    fun `a catch-up requires both a surviving due and a seen photo`() {
        assertEquals(
            AdvanceDecision(home = false, lock = false),
            GroupedAutoAdvancePolicy.catchUp(
                split = true,
                homeVisible = true,
                lockVisible = true,
                seen = SeenFlags(home = true, lock = true),
                due = DueFlags(),
            ),
        )
        assertEquals(
            AdvanceDecision(home = false, lock = false),
            GroupedAutoAdvancePolicy.catchUp(
                split = true,
                homeVisible = true,
                lockVisible = true,
                seen = SeenFlags(),
                due = DueFlags(home = true, lock = true),
            ),
        )
    }

    @Test
    fun `clearing a catch-up keeps the other due surface`() {
        val due = DueFlags(home = true, lock = true)
        val remaining = GroupedAutoAdvancePolicy.clearDue(due, AdvanceDecision(home = false, lock = true))

        assertEquals(DueFlags(home = true, lock = false), remaining)
        assertEquals(
            DueFlags(),
            GroupedAutoAdvancePolicy.clearDue(remaining, AdvanceDecision(home = true, lock = false)),
        )
    }

    @Test
    fun `a repeated screen off boundary keeps one due per surface`() {
        val seen = SeenFlags(home = true, lock = true)
        var due = DueFlags()
        repeat(5) {
            due = GroupedAutoAdvancePolicy.deferAtBoundary(split = true, seen = seen, due = due)
        }

        assertEquals(DueFlags(home = true, lock = true), due)
    }
}
