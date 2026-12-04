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

package deckers.thibault.aves.features.grouped_wallpaper

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

/**
 * The notification's picker walks a target without switching. It must wrap like
 * the engine's own rotation and degrade to nothing for an empty rotation.
 */
class GroupedGroupSelectionTest {
    private val groups = (1..7).map { number ->
        GroupedWallpaperGroupFile(id = "g$number", number = number, name = "group $number")
    }

    @Test
    fun `a forward step selects the next group`() {
        assertEquals("g2", GroupedGroupSelection.step(groups, fromId = "g1", delta = 1)?.id)
    }

    @Test
    fun `stepping repeatedly reaches a distant target without applying it`() {
        var current = "g1"
        repeat(4) { current = GroupedGroupSelection.step(groups, fromId = current, delta = 1)!!.id }
        assertEquals("g5", current)
    }

    @Test
    fun `a backward step wraps from the first group to the last`() {
        assertEquals("g7", GroupedGroupSelection.step(groups, fromId = "g1", delta = -1)?.id)
    }

    @Test
    fun `a forward step wraps from the last group to the first`() {
        assertEquals("g1", GroupedGroupSelection.step(groups, fromId = "g7", delta = 1)?.id)
    }

    @Test
    fun `an unknown current enters at the first or last group`() {
        assertEquals("g1", GroupedGroupSelection.step(groups, fromId = "none", delta = 1)?.id)
        assertEquals("g7", GroupedGroupSelection.step(groups, fromId = "none", delta = -1)?.id)
    }

    @Test
    fun `an empty rotation has no target`() {
        assertNull(GroupedGroupSelection.step(emptyList(), fromId = "g1", delta = 1))
    }
}
