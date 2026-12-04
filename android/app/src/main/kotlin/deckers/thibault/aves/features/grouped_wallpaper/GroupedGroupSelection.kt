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

/**
 * The pure target walk behind the notification's group picker.
 *
 * The bar selects a group first and only switches on confirm, so stepping must
 * never touch the wallpaper. The rotation wraps in both directions: from the
 * first group "previous" lands on the last one, exactly like the engine's own
 * rotation.
 */
object GroupedGroupSelection {
    /**
     * The group [delta] steps from [fromId], or null when the rotation is empty.
     *
     * An unknown [fromId] (group 0, or a stale id) enters at the first group for
     * a forward step and at the last one for a backward step.
     */
    fun step(groups: List<GroupedWallpaperGroupFile>, fromId: String, delta: Int): GroupedWallpaperGroupFile? {
        if (groups.isEmpty()) return null
        val index = groups.indexOfFirst { it.id == fromId }
        val start = if (index >= 0) index else if (delta > 0) -1 else 0
        val wrapped = ((start + delta) % groups.size + groups.size) % groups.size
        return groups[wrapped]
    }
}
