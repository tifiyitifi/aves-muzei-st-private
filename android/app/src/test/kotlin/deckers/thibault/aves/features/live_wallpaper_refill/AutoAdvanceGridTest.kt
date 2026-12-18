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
import org.junit.jupiter.api.Test

/**
 * The advance grid keeps its phase across runs: a bake takes seconds and a doze
 * delay can take minutes, and neither may push every later change back.
 */
class AutoAdvanceGridTest {
    private val period = 10 * 60_000L

    @Test
    fun `a fresh grid is one interval away`() {
        assertEquals(1_000_000L + period, AutoAdvanceGrid.next(anchor = 0L, periodMs = period, now = 1_000_000L))
    }

    @Test
    fun `a boundary run keeps the grid phase`() {
        // The run fired at 10:05 for the 10:00 boundary: the next is 10:10, not 10:15.
        assertEquals(1_200_000L, AutoAdvanceGrid.next(anchor = 600_000L, periodMs = period, now = 605_000L))
    }

    @Test
    fun `a late run skips the rounds it missed`() {
        // Dozed 25 minutes past the boundary: land on the next future point
        // instead of bursting through the two missed rounds.
        assertEquals(2_400_000L, AutoAdvanceGrid.next(anchor = 600_000L, periodMs = period, now = 2_100_000L))
    }

    @Test
    fun `a run a second before the boundary keeps it`() {
        assertEquals(600_000L, AutoAdvanceGrid.next(anchor = 600_000L, periodMs = period, now = 599_000L))
    }

    @Test
    fun `a clock moved backwards beyond a period starts a fresh grid`() {
        assertEquals(100_000L + period, AutoAdvanceGrid.next(anchor = 10_000_000L, periodMs = period, now = 100_000L))
    }

    @Test
    fun `a boundary exactly now moves to the next point`() {
        assertEquals(1_200_000L, AutoAdvanceGrid.next(anchor = 600_000L, periodMs = period, now = 600_000L))
    }
}
