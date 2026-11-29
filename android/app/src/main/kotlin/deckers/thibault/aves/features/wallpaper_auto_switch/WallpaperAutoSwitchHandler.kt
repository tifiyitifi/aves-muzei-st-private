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
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import deckers.thibault.aves.BuildConfig
import deckers.thibault.aves.channel.calls.Coresult.Companion.safe
import deckers.thibault.aves.utils.LogUtils
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

/**
 * Platform side of the automatic group switch: the identity of the connected
 * Wi-Fi network.
 *
 * A hidden network has no readable name, so the feature matches it by the saved
 * configuration instead. The raw configuration id is not what leaves this
 * class: rules live in the database, and the database is part of cloud backup
 * and device transfer (`data_extraction_rules.xml`), so a restored rule that
 * carried an id would identify an unrelated network on another device. Hashing
 * the id with the device-scoped `ANDROID_ID` keeps the stored value meaningful
 * only on the device that captured it.
 */
class WallpaperAutoSwitchHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "deckers.thibault/aves/wallpaper_auto_switch"

        private val LOG_TAG = LogUtils.createTag<WallpaperAutoSwitchHandler>()
        private const val UNKNOWN_SSID = "<unknown ssid>"

        /** Hex digits kept from the digest: 64 bits, far beyond the handful of saved networks. */
        private const val FINGERPRINT_LENGTH = 16
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "wifiIdentity" -> safe(call, result, ::wifiIdentity)
            else -> result.notImplemented()
        }
    }

    private fun wifiIdentity(call: MethodCall, result: MethodChannel.Result) {
        val info = wifiInfo()
        val ssid = normalizeSsid(info?.ssid)
        val networkId = info?.networkId ?: -1
        val fingerprint = if (networkId >= 0) fingerprintOf(networkId) else null
        if (BuildConfig.DEBUG) {
            // The raw id stays in the debug log: the stored form is only the hash.
            Log.d(LOG_TAG, "wifiIdentity networkId=$networkId ssid=${ssid != null} fingerprint=${fingerprint != null}")
        }
        result.success(mapOf("ssid" to ssid, "fingerprint" to fingerprint))
    }

    /**
     * The connected network's `WifiInfo`, preferring the one that exposes an id.
     *
     * The capabilities path is the modern one, but it follows the default
     * network: when Wi-Fi has no internet the default can be mobile while the
     * app still considers itself on Wi-Fi. The deprecated manager call is the
     * fallback, and either source may be redacted on a given build, so the one
     * with a usable id wins and the other is kept for the name.
     */
    private fun wifiInfo(): WifiInfo? {
        val modern = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val manager = context.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                val active = manager?.activeNetwork
                val info = if (manager != null && active != null) manager.getNetworkCapabilities(active)?.transportInfo else null
                info as? WifiInfo
            } catch (_: Throwable) {
                null
            }
        } else {
            null
        }
        val legacy = try {
            @Suppress("DEPRECATION")
            val manager = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            manager?.connectionInfo
        } catch (_: Throwable) {
            null
        }
        if (modern != null && modern.networkId >= 0) return modern
        if (legacy != null && legacy.networkId >= 0) return legacy
        return modern ?: legacy
    }

    /** Strips the platform's quoting; an unknown or empty name is null. */
    private fun normalizeSsid(raw: String?): String? {
        var value = raw?.trim().orEmpty()
        if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
            value = value.substring(1, value.length - 1).trim()
        }
        if (value.isEmpty() || value == UNKNOWN_SSID) return null
        return value
    }

    /** The device-local digest of a saved network, or null when no salt is available. */
    private fun fingerprintOf(networkId: Int): String? {
        val salt = androidId() ?: return null
        return try {
            val digest = MessageDigest.getInstance("SHA-256").digest("$salt:$networkId".toByteArray(Charsets.UTF_8))
            digest.take(FINGERPRINT_LENGTH / 2).joinToString("") { "%02x".format(it.toInt() and 0xff) }
        } catch (_: Throwable) {
            null
        }
    }

    private fun androidId(): String? = try {
        Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID)?.takeIf { it.isNotEmpty() }
    } catch (_: Throwable) {
        null
    }
}
