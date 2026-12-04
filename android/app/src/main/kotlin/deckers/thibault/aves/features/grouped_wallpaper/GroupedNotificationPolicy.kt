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
 * Whether the bar may exist in the current screen state.
 *
 * The notification is a single foreground-service notification, so it cannot be
 * posted on one surface and hidden on the other: the service has to switch its
 * foreground state with the keyguard. While the screen is off the lock screen is
 * the surface that comes next, so "lock screen" keeps the service alive (where
 * it is invisible anyway) and a shade-only choice stays quiet.
 */
object GroupedNotificationPolicy {
    fun shouldPost(
        lockScreen: Boolean,
        shade: Boolean,
        keyguardLocked: Boolean,
        interactive: Boolean,
    ): Boolean = when {
        !interactive -> lockScreen
        keyguardLocked -> lockScreen
        else -> shade
    }
}
