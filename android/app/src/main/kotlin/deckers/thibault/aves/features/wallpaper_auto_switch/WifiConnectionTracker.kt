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

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.util.Log
import deckers.thibault.aves.utils.LogUtils

/**
 * Watches the Wi-Fi connection so the one-shot access notice can re-arm after it
 * ends.
 *
 * The "already asked" marker persists in device-protected preferences, but a
 * connection has no persisted identity: while the Wi-Fi name is hidden the
 * platform exposes nothing stable to compare across process restarts. A
 * connection is therefore recognized only by observation in a live process: a
 * Wi-Fi network that was seen available here and is then lost has ended. Late
 * registration is harmless, because the current network's `onAvailable` only
 * records it; only a loss resets the notice. A disconnect that happens entirely
 * while no Aves process is alive is not observed, and the next connection may
 * not re-arm.
 */
internal object WifiConnectionTracker {
    private val LOG_TAG = LogUtils.createTag<WifiConnectionTracker>()

    private val wifiNetworks = mutableSetOf<Network>()
    private var manager: ConnectivityManager? = null
    private var callback: ConnectivityManager.NetworkCallback? = null

    @Synchronized
    fun ensure(context: Context) {
        if (callback != null) return
        val appContext = context.applicationContext
        val connectivity = appContext.getSystemService(ConnectivityManager::class.java) ?: return
        val networkCallback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = note(network)

            override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
                if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) wifiNetworks.add(network)
            }

            override fun onLost(network: Network) {
                if (wifiNetworks.remove(network)) {
                    Log.d(LOG_TAG, "wifi.connection ended")
                    WallpaperAutoSwitchNotice.onWifiConnectionLost(appContext)
                }
            }
        }
        try {
            connectivity.registerNetworkCallback(
                NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build(),
                networkCallback,
            )
            manager = connectivity
            callback = networkCallback
        } catch (t: Throwable) {
            // The notice still works, it just cannot re-arm on a new connection.
            Log.w(LOG_TAG, "failed to watch the Wi-Fi connection", t)
        }
    }

    private fun note(network: Network) {
        val capabilities = try {
            manager?.getNetworkCapabilities(network)
        } catch (_: Throwable) {
            null
        }
        if (capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true) wifiNetworks.add(network)
    }
}
