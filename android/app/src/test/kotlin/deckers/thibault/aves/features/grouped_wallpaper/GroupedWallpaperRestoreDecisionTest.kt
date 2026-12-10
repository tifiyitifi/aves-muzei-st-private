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
 * `restoreReasonFor`: when the app offers the grouped wallpaper back, and why.
 *
 * A reboot can leave the component bound while its service crashed before the
 * unlock, a ROM can bind the service to one surface only, and an OEM reset
 * leaves its own live wallpaper behind; the notice must tell those apart from a
 * wallpaper the user picked.
 */
class GroupedWallpaperRestoreDecisionTest {
    private fun reason(
        oursOnSystem: Boolean = false,
        oursOnLock: Boolean = false,
        running: Boolean = false,
        inUse: Boolean = true,
        otherUser: Boolean = false,
        staticWallpaper: Boolean = false,
    ) = restoreReasonFor(oursOnSystem, oursOnLock, running, inUse, otherUser, staticWallpaper)

    @Test
    fun `a bound service that is not running is stopped`() {
        assertEquals(RestoreReason.stopped, reason(oursOnLock = true))
    }

    @Test
    fun `a healthy wallpaper on both surfaces offers nothing`() {
        assertEquals(RestoreReason.none, reason(oursOnSystem = true, oursOnLock = true, running = true))
    }

    @Test
    fun `a null lock wallpaper follows the home one`() {
        // `FLAG_LOCK` is null when `mSystemWasBoth`: the lock screen draws the
        // home wallpaper, so a correct shared binding must not read as a loss.
        assertTrue(effectiveLockIsOurs(lockInfoPresent = false, lockIsOurs = false, systemIsOurs = true))
        assertFalse(effectiveLockIsOurs(lockInfoPresent = false, lockIsOurs = false, systemIsOurs = false))
    }

    @Test
    fun `an explicit lock wallpaper keeps its own answer`() {
        assertTrue(effectiveLockIsOurs(lockInfoPresent = true, lockIsOurs = true, systemIsOurs = false))
        assertFalse(effectiveLockIsOurs(lockInfoPresent = true, lockIsOurs = false, systemIsOurs = true))
    }

    @Test
    fun `a dead service that never played offers nothing`() {
        assertEquals(RestoreReason.none, reason(oursOnLock = true, inUse = false))
    }

    @Test
    fun `a lock-only binding is partial, not stopped`() {
        assertEquals(RestoreReason.partial, reason(oursOnLock = true, running = true))
    }

    @Test
    fun `a home-only binding is partial too`() {
        assertEquals(RestoreReason.partial, reason(oursOnSystem = true, running = true))
    }

    @Test
    fun `a user live wallpaper on the other surface is the user's choice`() {
        assertEquals(RestoreReason.none, reason(oursOnLock = true, running = true, otherUser = true))
    }

    @Test
    fun `a turned-off feature is not offered`() {
        assertEquals(RestoreReason.none, reason(oursOnLock = true, running = true, inUse = false))
    }

    @Test
    fun `an OEM live wallpaper is a reset, not a choice`() {
        assertEquals(RestoreReason.stopped, reason())
    }

    @Test
    fun `an OEM reset with no static wallpaper is stopped`() {
        assertEquals(RestoreReason.stopped, reason())
    }

    @Test
    fun `a static photo is the user's choice`() {
        assertEquals(RestoreReason.none, reason(staticWallpaper = true))
    }

    @Test
    fun `a user live wallpaper alone offers nothing`() {
        assertEquals(RestoreReason.none, reason(otherUser = true))
    }

    @Test
    fun `a wallpaper that never played offers nothing`() {
        assertEquals(RestoreReason.none, reason(inUse = false))
    }
}
