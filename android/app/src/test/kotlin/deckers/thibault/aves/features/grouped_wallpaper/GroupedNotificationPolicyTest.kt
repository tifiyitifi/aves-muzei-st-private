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

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/**
 * The bar follows the chosen surfaces: none posts nothing, one keeps the
 * foreground service only while that surface is showing, both posts everywhere.
 */
class GroupedNotificationPolicyTest {
    @Test
    fun `no surface posts nothing`() {
        assertFalse(GroupedNotificationPolicy.shouldPost(lockScreen = false, shade = false, keyguardLocked = true, interactive = true))
        assertFalse(GroupedNotificationPolicy.shouldPost(lockScreen = false, shade = false, keyguardLocked = false, interactive = true))
    }

    @Test
    fun `both surfaces post on the lock screen and in the shade`() {
        assertTrue(GroupedNotificationPolicy.shouldPost(lockScreen = true, shade = true, keyguardLocked = true, interactive = true))
        assertTrue(GroupedNotificationPolicy.shouldPost(lockScreen = true, shade = true, keyguardLocked = false, interactive = true))
    }

    @Test
    fun `the lock screen only stops while unlocked`() {
        assertTrue(GroupedNotificationPolicy.shouldPost(lockScreen = true, shade = false, keyguardLocked = true, interactive = true))
        assertFalse(GroupedNotificationPolicy.shouldPost(lockScreen = true, shade = false, keyguardLocked = false, interactive = true))
    }

    @Test
    fun `the shade only stops on the lock screen`() {
        assertFalse(GroupedNotificationPolicy.shouldPost(lockScreen = false, shade = true, keyguardLocked = true, interactive = true))
        assertTrue(GroupedNotificationPolicy.shouldPost(lockScreen = false, shade = true, keyguardLocked = false, interactive = true))
    }

    @Test
    fun `a sleeping screen keeps the service alive for the lock screen only`() {
        assertTrue(GroupedNotificationPolicy.shouldPost(lockScreen = true, shade = false, keyguardLocked = false, interactive = false))
        assertFalse(GroupedNotificationPolicy.shouldPost(lockScreen = false, shade = true, keyguardLocked = false, interactive = false))
    }
}
