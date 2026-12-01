package deckers.thibault.aves.features.visible_range

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.util.Log
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import deckers.thibault.aves.MainActivity
import deckers.thibault.aves.R
import deckers.thibault.aves.RouteNames
import deckers.thibault.aves.utils.image.BitmapUtils
import deckers.thibault.aves.utils.LogUtils
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

// App-wide home-screen shortcuts bound to a gallery visible range.
//
// Backs `RangeShortcutService` (lib/features/visible_range/services/). The
// pinned intent carries an opaque JSON spec owned by Dart, so adding a lock
// behavior never needs a native change. A group owns one shortcut id, which
// lets a re-create update the pinned entry instead of stacking duplicates.
//
// Cold and warm launches both forward the same extras through
// `MainActivity.extractIntentData`; this channel only pins, updates and lists.
//
// The compat layer is used for the whole path: the platform `ShortcutInfo` does
// not expose the pinned icon, while `ShortcutInfoCompat` does, which is what
// lets an update keep the artwork the user chose.
class RangeShortcutHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    // Decoding the chosen cover and the shortcut Binder calls must not run on
    // the platform main thread while the user is waiting in the pin sheet.
    private val ioScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "capability" -> result.success(capabilityMap())
            "list" -> ioScope.launch { result.success(listRangeShortcuts()) }
            "pin" -> ioScope.launch { pin(call, result) }
            else -> result.notImplemented()
        }
    }

    private fun capabilityMap(): Map<String, Boolean> {
        // Pinned shortcuts can be read back and updated from Android 8.
        // `ShortcutManagerCompat` can request a pin on 25, but the edit path
        // needs the pinned-shortcut API, so the whole feature waits for 26.
        val sdkOk = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
        return mapOf(
            "sdkOk" to sdkOk,
            "launcherSupportsPin" to (sdkOk && ShortcutManagerCompat.isRequestPinShortcutSupported(context)),
        )
    }

    private fun listRangeShortcuts(): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return emptyList()
        return try {
            ShortcutManagerCompat.getShortcuts(context, ShortcutManagerCompat.FLAG_MATCH_PINNED)
                .filter { it.id.startsWith(SHORTCUT_ID_PREFIX) }
                .mapNotNull { shortcut ->
                    val spec = shortcut.intent?.getStringExtra(MainActivity.EXTRA_KEY_RANGE_SHORTCUT) ?: return@mapNotNull null
                    mapOf<String, Any?>(
                        "id" to shortcut.id,
                        "label" to (shortcut.shortLabel?.toString() ?: ""),
                        "spec" to spec,
                    )
                }
        } catch (e: Exception) {
            Log.w(LOG_TAG, "failed to list range shortcuts", e)
            emptyList()
        }
    }

    private fun pin(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id")
        val label = call.argument<String>("label")
        val spec = call.argument<String>("spec")
        val iconBytes = call.argument<ByteArray>("iconBytes")
        if (id.isNullOrBlank() || label.isNullOrBlank() || spec.isNullOrBlank()) {
            result.error("range-shortcut-args", "id, label and spec are required", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.error("range-shortcut-sdk", "pinned shortcuts require Android 8+", null)
            return
        }

        val intent = buildIntent(id, spec)
        val bitmap = squareBitmap(iconBytes)
        try {
            val existing = ShortcutManagerCompat.getShortcuts(context, ShortcutManagerCompat.FLAG_MATCH_PINNED)
                .firstOrNull { it.id == id }
            val builder = ShortcutInfoCompat.Builder(context, id)
                .setShortLabel(label)
                .setIntent(intent)
            val icon: IconCompat? = if (bitmap != null) {
                IconCompat.createWithAdaptiveBitmap(bitmap)
            } else {
                existing?.icon
            }

            if (existing != null) {
                // Re-pinning an existing id would ask for confirmation again;
                // updating keeps the label, icon and payload configured here.
                if (icon != null) builder.setIcon(icon)
                result.success(ShortcutManagerCompat.updateShortcuts(context, listOf(builder.build())))
                return
            }

            if (!ShortcutManagerCompat.isRequestPinShortcutSupported(context)) {
                result.error("range-shortcut-unsupported", "launcher does not support pinning", null)
                return
            }
            // Shortcut adaptive icons live in `mipmap`, not `drawable`, so the
            // fallback matches the collection shortcut's artwork.
            builder.setIcon(icon ?: IconCompat.createWithResource(context, R.mipmap.ic_shortcut_collection))
            ShortcutManagerCompat.requestPinShortcut(context, builder.build(), null)
            result.success(true)
        } catch (e: Exception) {
            Log.w(LOG_TAG, "failed to pin range shortcut id=$id", e)
            result.error("range-shortcut-failed", e.message, null)
        }
    }

    private fun buildIntent(id: String, spec: String): Intent {
        return Intent(Intent.ACTION_MAIN, null, context, MainActivity::class.java)
            .putExtra(MainActivity.EXTRA_KEY_PAGE, RouteNames.COLLECTION_PAGE)
            .putExtra(MainActivity.EXTRA_KEY_RANGE_SHORTCUT, spec)
            .putExtra(MainActivity.EXTRA_KEY_RANGE_SHORTCUT_ID, id)
    }

    private fun squareBitmap(bytes: ByteArray?): Bitmap? {
        if (bytes == null || bytes.isEmpty()) return null
        val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        return BitmapUtils.centerSquareCrop(context, decoded, 256)
    }

    companion object {
        private val LOG_TAG = LogUtils.createTag<RangeShortcutHandler>()
        const val CHANNEL = "deckers.thibault/aves/range_shortcut"
        const val SHORTCUT_ID_PREFIX = "aves_range_"
    }
}
