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

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles the Wi-Fi access notice's actions.
 *
 * Static so it works even when the app process that posted the notice has been
 * killed in the meantime. The repair action cancels the notice first, so a
 * dismissed request does not linger after its cause was addressed.
 */
class WallpaperAutoSwitchNoticeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val appContext = context.applicationContext
        when (intent?.action) {
            WallpaperAutoSwitchNotice.ACTION_CANCEL -> WallpaperAutoSwitchNotice.cancelByUser(appContext)
            WallpaperAutoSwitchNotice.ACTION_GRANT -> {
                WallpaperAutoSwitchNotice.cancelByUser(appContext)
                WallpaperAutoSwitchNotice.openRepair(appContext, intent.getStringExtra(WallpaperAutoSwitchNotice.EXTRA_CAUSE))
            }
        }
    }
}
