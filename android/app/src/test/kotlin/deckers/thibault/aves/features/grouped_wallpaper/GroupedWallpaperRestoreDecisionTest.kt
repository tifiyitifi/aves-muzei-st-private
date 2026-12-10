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
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/**
 * `restoreBinding` / `shouldOfferRestore`: when a lost wallpaper is offered back.
 *
 * A reboot can leave the component bound while its service crashed before the
 * unlock, and an OEM reset leaves its own live wallpaper behind; the app must
 * tell those from a wallpaper the user picked.
 */
class GroupedWallpaperRestoreDecisionTest {
    @Test
    fun `a bound service that is not running is offered back`() {
        assertTrue(
            shouldOfferRestore(
                binding = RestoreBinding.ours,
                serviceRunning = false,
                inUse = true,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `a healthy bound service is not offered`() {
        assertFalse(
            shouldOfferRestore(
                binding = RestoreBinding.ours,
                serviceRunning = true,
                inUse = true,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `a dead service that never played is not offered`() {
        assertFalse(
            shouldOfferRestore(
                binding = RestoreBinding.ours,
                serviceRunning = false,
                inUse = false,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `another live wallpaper installed by the user is their choice`() {
        assertFalse(
            shouldOfferRestore(
                binding = RestoreBinding.otherLiveUser,
                serviceRunning = true,
                inUse = true,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `an OEM live wallpaper is a reset, not a choice`() {
        assertTrue(
            shouldOfferRestore(
                binding = RestoreBinding.otherLiveSystem,
                serviceRunning = false,
                inUse = true,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `an OEM reset with no static wallpaper is offered back`() {
        assertTrue(
            shouldOfferRestore(
                binding = RestoreBinding.none,
                serviceRunning = false,
                inUse = true,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `a static photo is the user's choice`() {
        assertFalse(
            shouldOfferRestore(
                binding = RestoreBinding.none,
                serviceRunning = false,
                inUse = true,
                staticWallpaper = true,
            ),
        )
    }

    @Test
    fun `a wallpaper that never played is not offered`() {
        assertFalse(
            shouldOfferRestore(
                binding = RestoreBinding.none,
                serviceRunning = false,
                inUse = false,
                staticWallpaper = false,
            ),
        )
    }

    @Test
    fun `a dead lock component is ours even when home shows the OEM fallback`() {
        assertEquals(
            RestoreBinding.ours,
            restoreBinding(
                oursOnSystem = false,
                oursOnLock = true,
                liveOnSystem = true,
                liveOnLock = false,
                otherIsSystem = true,
            ),
        )
    }

    @Test
    fun `a system live wallpaper alone is the OEM fallback`() {
        assertEquals(
            RestoreBinding.otherLiveSystem,
            restoreBinding(
                oursOnSystem = false,
                oursOnLock = false,
                liveOnSystem = true,
                liveOnLock = false,
                otherIsSystem = true,
            ),
        )
    }

    @Test
    fun `a user live wallpaper is the user's choice`() {
        assertEquals(
            RestoreBinding.otherLiveUser,
            restoreBinding(
                oursOnSystem = false,
                oursOnLock = false,
                liveOnSystem = true,
                liveOnLock = false,
                otherIsSystem = false,
            ),
        )
    }

    @Test
    fun `no live wallpaper on either surface is none`() {
        assertEquals(
            RestoreBinding.none,
            restoreBinding(
                oursOnSystem = false,
                oursOnLock = false,
                liveOnSystem = false,
                liveOnLock = false,
                otherIsSystem = false,
            ),
        )
    }
}
