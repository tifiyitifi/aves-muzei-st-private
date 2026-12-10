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

import android.app.WallpaperManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.UserManager
import android.util.Log

/**
 * Why the app should offer the grouped wallpaper back.
 *
 * The names travel across the channel, so the notice can word the offer instead
 * of always claiming the wallpaper "stopped".
 */
enum class RestoreReason(val wire: String) {
    /** Nothing to offer. */
    none("none"),

    /** The wallpaper is gone from every surface. */
    stopped("stopped"),

    /** The service is alive but the system draws it on one surface only. */
    partial("partial"),
}

/**
 * Whether the lock surface draws our service.
 *
 * A null `FLAG_LOCK` wallpaper is not "no lock wallpaper": it means the lock
 * screen follows the home one (`mSystemWasBoth`). Reading it as "not ours" made
 * a correctly applied wallpaper look like a one-surface loss forever.
 */
internal fun effectiveLockIsOurs(lockInfoPresent: Boolean, lockIsOurs: Boolean, systemIsOurs: Boolean): Boolean =
    if (lockInfoPresent) lockIsOurs else systemIsOurs

/**
 * One pure decision over the platform facts.
 *
 * Live wallpapers are separate per surface from Android 14, and an OEM reset
 * leaves its own live wallpaper behind, so "the other surface shows another
 * wallpaper" alone does not mean the user chose it:
 * - ours but not running: the component survived while its engine did not (a
 *   reboot crash), on either surface; offer when a baked state says it played;
 * - ours and running on one surface only: the ROM bound it there and left the
 *   other surface to its fallback, so the offer names that, unless the other
 *   surface is a live wallpaper the user installed;
 * - ours on both and running: nothing to do;
 * - ours nowhere: another live wallpaper the user installed is their choice; a
 *   system one is the OEM's fallback and is offered, and so is a reset that left
 *   no static photo behind.
 */
internal fun restoreReasonFor(
    oursOnSystem: Boolean,
    oursOnLock: Boolean,
    serviceRunning: Boolean,
    inUse: Boolean,
    otherIsUserLive: Boolean,
    staticWallpaper: Boolean,
): RestoreReason {
    if (!oursOnSystem && !oursOnLock) {
        if (!inUse || otherIsUserLive) return RestoreReason.none
        // A static photo is also the user's own choice; the OEM's reset leaves
        // no wallpaper file behind.
        if (staticWallpaper) return RestoreReason.none
        return RestoreReason.stopped
    }
    if (!serviceRunning) return if (inUse) RestoreReason.stopped else RestoreReason.none
    if (oursOnSystem && oursOnLock) return RestoreReason.none
    if (!inUse || otherIsUserLive) return RestoreReason.none
    return RestoreReason.partial
}

/**
 * Whether credential-encrypted storage is readable now.
 *
 * The grouped wallpaper service is `directBootAware` and starts before the
 * first unlock, when `filesDir` and the default `SharedPreferences` are not
 * available. Direct boot only exists from Android 7, so older devices are
 * always unlocked.
 */
internal fun canUseCredentialStorage(context: Context): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return true
    val userManager = context.getSystemService(Context.USER_SERVICE) as? UserManager ?: return true
    return userManager.isUserUnlocked
}

/**
 * Brings the grouped wallpaper back after the system dropped it.
 *
 * AOSP rebinds a live wallpaper component when the app's package is replaced, but
 * some OEM builds (MIUI observed) reset the wallpaper to their default instead.
 * The baked state is untouched in that case, so the only thing missing is the
 * component binding, and nothing in the app would ever restore it: the user had
 * to open the system chooser again after every update.
 *
 * Binding is silent only where the platform allows it: `SET_WALLPAPER_COMPONENT` is
 * a `signature|privileged` permission, so a normal install is refused. On such
 * builds the app carries the message itself ([restoreOffer] drives an in-app
 * notice; the package-replaced path also posts a one-tap notification), because an
 * OEM that resets the wallpaper also tends to silence the app's notifications.
 * Either way the restore is deliberately narrow: it only runs when the wallpaper
 * was in use, and never takes back a live wallpaper the user picked or a static
 * photo they set.
 */
object GroupedWallpaperRestore {
    private const val TAG = "AvesGroupedWallpaper"

    /**
     * The permission that allows binding a live wallpaper.
     *
     * It is not in the public SDK (`SET_WALLPAPER_COMPONENT`), so it is spelled out;
     * the platform keeps it at `signature|privileged` level.
     */
    private const val PERMISSION_SET_WALLPAPER_COMPONENT = "android.permission.SET_WALLPAPER_COMPONENT"

    private const val PREFERENCES_NAME = "grouped_wallpaper_restore"
    private const val KEY_HINT_SHOWN = "hintShown"

    /**
     * How long a baked state still counts as "the wallpaper was in use".
     *
     * `state.json` is only rewritten while the engine runs, so an old one means
     * the feature was left alone for a long time; restoring it after months would
     * be a surprise, and the hint is a better answer than silently taking over.
     */
    private const val MAX_AGE_MILLIS = 30L * 24 * 60 * 60 * 1000

    /**
     * Statuses that still mean the user wants the wallpaper.
     *
     * Only `disabled` opts out: the user turned the feature off. The other statuses
     * are runtime conditions (no usable photo, group unavailable) that the page
     * explains, and the user is still running the wallpaper.
     */
    private val inUseStatuses = setOf(
        GroupedWallpaperFileState.STATUS_READY,
        GroupedWallpaperFileState.STATUS_LOCKED,
        GroupedWallpaperFileState.STATUS_EMPTY_GROUP,
        GroupedWallpaperFileState.STATUS_UNAVAILABLE,
    )

    /**
     * Whether the grouped wallpaper was in use and the system dropped it.
     *
     * This is the one case where offering the wallpaper back is right, so the
     * decision lives here only: the restore paths act on it, and the app asks for
     * it to show its own notice. Only the platform can tell the OEM's fallback
     * from a wallpaper the user picked, because both report the component as
     * simply not ours.
     *
     * Side-effect free, so the app can re-ask every time it comes back.
     */
    fun restoreOffer(context: Context): Boolean = restoreReason(context) != RestoreReason.none

    /**
     * The reason behind [restoreOffer], so the notice can name the loss.
     *
     * Side-effect free like the offer itself: the app asks on every return and
     * the page asks whenever it refreshes its engine.
     */
    fun restoreReason(context: Context): RestoreReason {
        val manager = WallpaperManager.getInstance(context)
        val oursName = GroupedLiveWallpaperService::class.java.name
        val system = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                manager.getWallpaperInfo(WallpaperManager.FLAG_SYSTEM)
            } else {
                manager.wallpaperInfo
            }
        } catch (t: Throwable) {
            // Without the answer there is no safe decision: guessing could replace
            // a wallpaper the user just chose.
            Log.w(TAG, "restore.stateUnavailable", t)
            return RestoreReason.none
        }
        val lock = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                manager.getWallpaperInfo(WallpaperManager.FLAG_LOCK)
            } else {
                null
            }
        } catch (t: Throwable) {
            // The home answer still decides on its own; an unreadable lock is
            // treated as no lock wallpaper instead of losing the whole probe.
            Log.w(TAG, "restore.lockStateUnavailable", t)
            null
        }
        val oursOnSystem = system?.serviceName == oursName
        val oursOnLock = effectiveLockIsOurs(
            lockInfoPresent = lock != null,
            lockIsOurs = lock?.serviceName == oursName,
            systemIsOurs = oursOnSystem,
        )
        val running = GroupedLiveWallpaperService.isRunning
        val otherIsUserLive = listOfNotNull(system, lock)
            .filter { it.serviceName != oursName }
            .any { !isSystemPackage(context, it.packageName) }
        // The probe is the only place that sees the platform's answer, so its
        // inputs are logged together: a reset and a wallpaper the user picked
        // are otherwise indistinguishable in a bug report.
        val inUse = wasInUse(context)
        val static = if (oursOnSystem || oursOnLock) false else hasStaticWallpaper(manager)
        val reason = restoreReasonFor(oursOnSystem, oursOnLock, running, inUse, otherIsUserLive, static)
        Log.i(TAG, "restore.probe system=$system lock=$lock running=$running inUse=$inUse otherUser=$otherIsUserLive static=$static reason=${reason.wire}")
        return reason
    }

    /**
     * Whether a live wallpaper package belongs to the system image.
     *
     * The OEM's fallback after a reset is its own live wallpaper, which must
     * not read as the user's choice. An unknown package is treated as the
     * user's, so the restore never offers over a wallpaper it cannot classify.
     */
    private fun isSystemPackage(context: Context, packageName: String): Boolean = try {
        val info = context.packageManager.getApplicationInfo(packageName, 0)
        (info.flags and (ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)) != 0
    } catch (t: Throwable) {
        Log.w(TAG, "restore.unknownPackage package=$packageName", t)
        false
    }

    /**
     * Puts the wallpaper back when the package was replaced and the app is not
     * open.
     *
     * The notification is the only thing that can reach the user here, so it is
     * posted when the binding is refused. Idempotent: while the wallpaper is
     * still bound [restoreOffer] returns false.
     *
     * @return whether the wallpaper was bound again.
     */
    fun restoreAfterReplace(context: Context): Boolean = restore(context, postHint = true)

    /**
     * Puts the wallpaper back when the app starts.
     *
     * No notification here: the app is being opened, and the in-app notice
     * ([restoreOffer] driving `GroupedWallpaperRestoreBody`) already offers the
     * same one tap without leaving a stale bar behind.
     *
     * @return whether the wallpaper was bound again.
     */
    fun restoreOnStart(context: Context): Boolean = restore(context, postHint = false)

    /**
     * Puts the wallpaper back after a reboot.
     *
     * A reboot can leave the component bound while its service crashed before
     * the unlock. The user is not in the app to see the in-app notice then, so
     * this path may post the one-tap hint; a service that comes back cancels it.
     *
     * @return whether the wallpaper was bound again.
     */
    fun restoreOnBoot(context: Context): Boolean = restore(context, postHint = true)

    private fun restore(context: Context, postHint: Boolean): Boolean {
        val reason = restoreReason(context)
        if (reason == RestoreReason.none) return false
        // The hint's wording is "the wallpaper stopped", which is false for a
        // partial binding: the lock screen is drawing normally, and the in-app
        // strip says what is actually missing.
        val notify = postHint && reason == RestoreReason.stopped

        val manager = WallpaperManager.getInstance(context)
        val component = ComponentName(context, GroupedLiveWallpaperService::class.java)
        if (!canBindSilently(context)) {
            // `SET_WALLPAPER_COMPONENT` is a signature|privileged permission, so a
            // normal install can never bind the component itself. Only the
            // background path can notify; the in-app notice covers the rest.
            Log.i(TAG, "restore.hint silent binding needs a system permission reason=${reason.wire}")
            if (notify) postHintOnce(context)
            return false
        }

        return try {
            bindComponent(manager, component)
            val bound = isOursBound(manager)
            Log.i(TAG, "restore.done component=$component bound=$bound")
            onWallpaperActive(context)
            true
        } catch (t: Throwable) {
            // An OEM may still refuse the component; the hint is what is left.
            Log.w(TAG, "restore.failed component=$component", t)
            if (notify) postHintOnce(context)
            false
        }
    }

    /** Whether either surface is bound to this app's service. */
    private fun isOursBound(manager: WallpaperManager): Boolean {
        val ours = GroupedLiveWallpaperService::class.java.name
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            manager.getWallpaperInfo(WallpaperManager.FLAG_SYSTEM)?.serviceName == ours ||
                manager.getWallpaperInfo(WallpaperManager.FLAG_LOCK)?.serviceName == ours
        } else {
            manager.wallpaperInfo?.serviceName == ours
        }
    }

    /**
     * Binds [component] as the system wallpaper.
     *
     * The SDK exposes no way to do this without the user: the documented
     * `ACTION_CHANGE_LIVE_WALLPAPER` intent opens the preview screen and needs a
     * tap. The operation is also a `signature|privileged` permission, so only a
     * build that holds it reaches this call at all; reflection is the sole route to
     * the hidden method, and the caller turns any failure into the hint.
     */
    private fun bindComponent(manager: WallpaperManager, component: ComponentName) {
        val method = WallpaperManager::class.java.getMethod("setWallpaperComponent", ComponentName::class.java)
        method.invoke(manager, component)
    }

    /** Whether this install may bind a live wallpaper without asking the user. */
    private fun canBindSilently(context: Context): Boolean = try {
        context.checkSelfPermission(PERMISSION_SET_WALLPAPER_COMPONENT) == PackageManager.PERMISSION_GRANTED
    } catch (t: Throwable) {
        false
    }

    /**
     * Drops a pending hint, because the wallpaper is bound again.
     *
     * Called by the service too: re-applying the wallpaper by hand makes an old
     * "it stopped" notification stale, and a later loss must be able to hint again.
     */
    fun onWallpaperActive(context: Context) {
        // The service may be created before the first unlock; the hint record
        // lives in credential-encrypted preferences and is cleared after it.
        if (!canUseCredentialStorage(context)) return
        GroupedWallpaperNotification.cancelRestoreHint(context)
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_HINT_SHOWN)
            .apply()
    }

    /** Whether the baked state says the wallpaper was in use, and recently so. */
    private fun wasInUse(context: Context): Boolean {
        val state = GroupedWallpaperStateFile.read(context) ?: return false
        if (state.status !in inUseStatuses) return false
        val written = GroupedWallpaperStateFile.stateFile(context).lastModified()
        return System.currentTimeMillis() - written <= MAX_AGE_MILLIS
    }

    /**
     * Whether a static wallpaper is set, which is what the OEM falls back to.
     *
     * The answer is unavailable on some builds; then this reports `true`, so an
     * unknown case can only hint and never replace a photo.
     */
    private fun hasStaticWallpaper(manager: WallpaperManager): Boolean {
        var file: ParcelFileDescriptor? = null
        return try {
            file = manager.getWallpaperFile(WallpaperManager.FLAG_SYSTEM)
            file != null
        } catch (t: Throwable) {
            Log.w(TAG, "restore.wallpaperFileUnavailable", t)
            true
        } finally {
            try {
                file?.close()
            } catch (t: Throwable) {
                Log.w(TAG, "restore.wallpaperFileCloseFailed", t)
            }
        }
    }

    /**
     * Posts the hint at most once per loss.
     *
     * The user may see it on every start otherwise, and a wallpaper notification is
     * not important enough to nag about.
     */
    private fun postHintOnce(context: Context) {
        if (!canUseCredentialStorage(context)) return
        val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
        if (preferences.getBoolean(KEY_HINT_SHOWN, false)) return
        preferences.edit().putBoolean(KEY_HINT_SHOWN, true).apply()
        GroupedWallpaperNotification.postRestoreHint(context)
    }
}
