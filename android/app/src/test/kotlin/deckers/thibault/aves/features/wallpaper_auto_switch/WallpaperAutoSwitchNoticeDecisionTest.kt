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

package deckers.thibault.aves.features.wallpaper_auto_switch

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/**
 * The Wi-Fi access notice's pure decisions: which repair path to offer and when
 * the ongoing notice must be posted, left alone or kept canceled.
 */
class WallpaperAutoSwitchNoticeDecisionTest {
    private fun cause(
        fine: Boolean = true,
        nearbyRequired: Boolean = true,
        nearby: Boolean = true,
        location: Boolean = true,
    ) = classifyWifiAccessNoticeCause(fine, nearbyRequired, nearby, location)

    @Test
    fun `a missing precise location permission asks for permission first`() {
        assertEquals(WifiAccessNoticeCause.permission, cause(fine = false, location = false))
    }

    @Test
    fun `a missing nearby Wi-Fi permission on Android 13 and newer asks for permission`() {
        assertEquals(WifiAccessNoticeCause.permission, cause(nearbyRequired = true, nearby = false))
        assertEquals(WifiAccessNoticeCause.locationOff, cause(nearbyRequired = false, nearby = false, location = false))
    }

    @Test
    fun `granted permissions with location services off ask for location`() {
        assertEquals(WifiAccessNoticeCause.locationOff, cause(location = false))
    }

    @Test
    fun `all grants in place still open the app repair path when the name stays unreadable`() {
        assertEquals(WifiAccessNoticeCause.permission, cause())
    }

    @Test
    fun `a disabled notification channel never pretends to post`() {
        assertFalse(shouldPostWifiAccessNotice(notificationsEnabled = false, notificationActive = false, postedCause = null, canceledCause = null, cause = WifiAccessNoticeCause.permission))
    }

    @Test
    fun `an active notice of the same cause is left alone`() {
        assertFalse(
            shouldPostWifiAccessNotice(
                notificationsEnabled = true,
                notificationActive = true,
                postedCause = "permission",
                canceledCause = null,
                cause = WifiAccessNoticeCause.permission,
            ),
        )
    }

    @Test
    fun `a changed cause refreshes the visible notice`() {
        assertTrue(
            shouldPostWifiAccessNotice(
                notificationsEnabled = true,
                notificationActive = true,
                postedCause = "permission",
                canceledCause = null,
                cause = WifiAccessNoticeCause.locationOff,
            ),
        )
    }

    @Test
    fun `a canceled cause stays suppressed while the same cause persists`() {
        assertFalse(
            shouldPostWifiAccessNotice(
                notificationsEnabled = true,
                notificationActive = false,
                postedCause = null,
                canceledCause = "locationOff",
                cause = WifiAccessNoticeCause.locationOff,
            ),
        )
    }

    @Test
    fun `a new cause or a cleared cancel can post again`() {
        assertTrue(
            shouldPostWifiAccessNotice(
                notificationsEnabled = true,
                notificationActive = false,
                postedCause = null,
                canceledCause = "permission",
                cause = WifiAccessNoticeCause.locationOff,
            ),
        )
        assertTrue(
            shouldPostWifiAccessNotice(
                notificationsEnabled = true,
                notificationActive = false,
                postedCause = null,
                canceledCause = null,
                cause = WifiAccessNoticeCause.permission,
            ),
        )
    }
}
