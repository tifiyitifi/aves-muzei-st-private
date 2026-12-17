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

import android.Manifest
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.media.RingtoneManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import deckers.thibault.aves.MainActivity
import deckers.thibault.aves.R
import deckers.thibault.aves.utils.LogUtils

/** Why a named Wi-Fi condition cannot be judged right now. */
internal enum class WifiAccessNoticeCause(val wire: String) {
    permission("permission"),
    locationOff("locationOff"),
}

/**
 * Picks the one action that can remove the block.
 *
 * Missing permissions win over location services because the permission flow
 * opens the app and can continue to location settings afterwards. An unreadable
 * name with every grant in place still opens the app's repair path instead of
 * guessing why the platform redacted it.
 */
internal fun classifyWifiAccessNoticeCause(
    fineLocationGranted: Boolean,
    nearbyRequired: Boolean,
    nearbyGranted: Boolean,
    locationServicesEnabled: Boolean,
): WifiAccessNoticeCause = when {
    !fineLocationGranted || (nearbyRequired && !nearbyGranted) -> WifiAccessNoticeCause.permission
    !locationServicesEnabled -> WifiAccessNoticeCause.locationOff
    else -> WifiAccessNoticeCause.permission
}

/**
 * Whether to (re)post the ongoing notice instead of staying silent.
 *
 * A visible notice of the current cause is left alone. A canceled cause stays
 * suppressed until the cause clears or changes, so an explicit cancel does not
 * come back on every evaluation. Re-posting after a reboot or an OEM wipe is
 * allowed because no active notice exists and no cancel was recorded.
 */
internal fun shouldPostWifiAccessNotice(
    notificationsEnabled: Boolean,
    notificationActive: Boolean,
    postedCause: String?,
    canceledCause: String?,
    cause: WifiAccessNoticeCause,
): Boolean {
    if (!notificationsEnabled) return false
    if (notificationActive && postedCause == cause.wire) return false
    if (!notificationActive && canceledCause == cause.wire) return false
    return true
}

/**
 * Asks for Wi-Fi access when a named automatic-switch rule cannot read the
 * connected SSID.
 *
 * The notice is ongoing so it cannot be swiped away by accident; only the
 * explicit Cancel action (or resolving the block) removes it. Its action opens
 * the app's repair flow for a missing permission and the system location page
 * for location services. When notifications are disabled the native check
 * reports that fact and the in-app banner remains the fallback.
 */
object WallpaperAutoSwitchNotice {
    private val LOG_TAG = LogUtils.createTag<WallpaperAutoSwitchNotice>()

    const val CHANNEL_ID = "wallpaper_auto_switch"
    const val NOTICE_ID = 7310
    const val ACTION_CANCEL = "deckers.thibault.aves.action.CANCEL_WIFI_ACCESS_NOTICE"

    private const val FIX_WIFI_ROUTE = "/wallpaper_auto_switch/fix_wifi"
    private const val PREF_NAME = "wallpaper_auto_switch_notice"
    private const val PREF_POSTED_CAUSE = "posted_cause"
    private const val PREF_CANCELED_CAUSE = "canceled_cause"

    private const val REQUEST_GRANT_PERMISSION = 7201
    private const val REQUEST_GRANT_LOCATION = 7202
    private const val REQUEST_CANCEL = 7203

    private fun storage(context: Context): Context = context.createDeviceProtectedStorageContext()

    private fun prefs(context: Context) = storage(context).getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)

    /**
     * Updates the notice from one evaluation.
     *
     * @return whether a notice was posted or refreshed.
     */
    fun update(context: Context, blocked: Boolean): Boolean {
        if (!blocked) {
            cancelAndClear(context)
            return false
        }
        val notificationsEnabled = notificationsEnabled(context)
        if (!notificationsEnabled) {
            Log.w(LOG_TAG, "wifi.notice skipped: notifications are disabled or the channel is blocked")
            return false
        }
        val cause = currentCause(context)
        val active = isNoticeActive(context)
        val shared = prefs(context)
        val postedCause = shared.getString(PREF_POSTED_CAUSE, null)
        val canceledCause = shared.getString(PREF_CANCELED_CAUSE, null)
        if (!shouldPostWifiAccessNotice(notificationsEnabled, active, postedCause, canceledCause, cause)) {
            return false
        }
        ensureChannel(context)
        val notification = build(context, cause)
        return try {
            NotificationManagerCompat.from(context).notify(NOTICE_ID, notification)
            val editor = shared.edit().putString(PREF_POSTED_CAUSE, cause.wire)
            if (canceledCause != null && canceledCause != cause.wire) editor.remove(PREF_CANCELED_CAUSE)
            editor.apply()
            Log.i(LOG_TAG, "wifi.notice posted cause=${cause.wire}")
            true
        } catch (t: Throwable) {
            Log.w(LOG_TAG, "failed to post the Wi-Fi access notice", t)
            false
        }
    }

    /** The user chose Cancel: suppress this cause and stop asking until it changes. */
    fun cancelByUser(context: Context) {
        val shared = prefs(context)
        val cause = shared.getString(PREF_POSTED_CAUSE, null)
        val editor = shared.edit().remove(PREF_POSTED_CAUSE)
        if (cause != null) editor.putString(PREF_CANCELED_CAUSE, cause)
        editor.apply()
        cancelOnly(context)
        Log.i(LOG_TAG, "wifi.notice canceled cause=$cause")
    }

    private fun cancelAndClear(context: Context) {
        prefs(context).edit().remove(PREF_POSTED_CAUSE).remove(PREF_CANCELED_CAUSE).apply()
        cancelOnly(context)
    }

    private fun cancelOnly(context: Context) {
        try {
            NotificationManagerCompat.from(context).cancel(NOTICE_ID)
        } catch (t: Throwable) {
            Log.w(LOG_TAG, "failed to cancel the Wi-Fi access notice", t)
        }
    }

    private fun notificationsEnabled(context: Context): Boolean {
        val manager = NotificationManagerCompat.from(context)
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val channel = manager.getNotificationChannel(CHANNEL_ID) ?: return true
        return channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    private fun isNoticeActive(context: Context): Boolean = try {
        val manager = context.getSystemService(NotificationManager::class.java)
        manager?.activeNotifications?.any { it.id == NOTICE_ID } == true
    } catch (_: Throwable) {
        false
    }

    private fun currentCause(context: Context): WifiAccessNoticeCause {
        val fine = ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val nearbyRequired = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
        val nearby = !nearbyRequired ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.NEARBY_WIFI_DEVICES) == PackageManager.PERMISSION_GRANTED
        val locationServices = try {
            val locationManager = context.getSystemService(LocationManager::class.java)
            locationManager != null && LocationManagerCompat.isLocationEnabled(locationManager)
        } catch (_: Throwable) {
            false
        }
        return classifyWifiAccessNoticeCause(
            fineLocationGranted = fine,
            nearbyRequired = nearbyRequired,
            nearbyGranted = nearby,
            locationServicesEnabled = locationServices,
        )
    }

    private fun ensureChannel(context: Context) {
        val channel = NotificationChannelCompat.Builder(CHANNEL_ID, NotificationManagerCompat.IMPORTANCE_HIGH)
            .setName(context.getString(R.string.wallpaper_auto_switch_channel_name))
            .setShowBadge(false)
            // MIUI/HyperOS filters silent notifications from the shade/lock screen;
            // the high-importance channel with a sound keeps this request visible.
            .setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION), null)
            .setVibrationEnabled(false)
            .build()
        NotificationManagerCompat.from(context).createNotificationChannel(channel)
    }

    private fun build(context: Context, cause: WifiAccessNoticeCause) =
        NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(
                context.getString(
                    if (cause == WifiAccessNoticeCause.permission) {
                        R.string.wallpaper_auto_switch_wifi_notice_permission_title
                    } else {
                        R.string.wallpaper_auto_switch_wifi_notice_location_title
                    },
                ),
            )
            .setContentText(
                context.getString(
                    if (cause == WifiAccessNoticeCause.permission) {
                        R.string.wallpaper_auto_switch_wifi_notice_permission_text
                    } else {
                        R.string.wallpaper_auto_switch_wifi_notice_location_text
                    },
                ),
            )
            .setStyle(
                NotificationCompat.BigTextStyle().bigText(
                    context.getString(
                        if (cause == WifiAccessNoticeCause.permission) {
                            R.string.wallpaper_auto_switch_wifi_notice_permission_text
                        } else {
                            R.string.wallpaper_auto_switch_wifi_notice_location_text
                        },
                    ),
                ),
            )
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(grantIntent(context, cause))
            .addAction(
                0,
                context.getString(
                    if (cause == WifiAccessNoticeCause.permission) {
                        R.string.wallpaper_auto_switch_wifi_notice_action_grant
                    } else {
                        R.string.wallpaper_auto_switch_wifi_notice_action_location
                    },
                ),
                grantIntent(context, cause),
            )
            .addAction(0, context.getString(R.string.wallpaper_auto_switch_wifi_notice_action_cancel), cancelIntent(context))
            .build()

    private fun grantIntent(context: Context, cause: WifiAccessNoticeCause): PendingIntent {
        if (cause == WifiAccessNoticeCause.locationOff) {
            return PendingIntent.getActivity(
                context,
                REQUEST_GRANT_LOCATION,
                Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        return PendingIntent.getActivity(
            context,
            REQUEST_GRANT_PERMISSION,
            Intent(context, MainActivity::class.java)
                .setAction(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
                .putExtra(MainActivity.EXTRA_KEY_PAGE, FIX_WIFI_ROUTE)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun cancelIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_CANCEL,
        Intent(context, WallpaperAutoSwitchNoticeReceiver::class.java).setAction(ACTION_CANCEL),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
