package deckers.thibault.aves.features.batch

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import androidx.exifinterface.media.ExifInterface
import androidx.core.net.toUri
import com.dot.gallery.core.decoder.format.ImageReencoder
import com.dot.gallery.core.util.SafeExif
import com.dot.gallery.core.util.ext.copyExifToUri
import com.dot.gallery.core.util.ext.saveImageEncoded
import com.dot.gallery.core.util.ext.saveImageStreaming
import com.dot.gallery.feature_node.domain.model.editor.Adjustment
import com.dot.gallery.feature_node.domain.model.editor.TileBehavior
import com.dot.gallery.feature_node.presentation.edit.bake.EditReplay
import com.dot.gallery.feature_node.presentation.edit.bake.TiledBakeEngine
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Headless full-resolution bake for the batch pipeline.
 *
 * The editor's save path lives inside `EditViewModel` (Compose, Glide, an
 * Activity); a batch job has none of those. This runner reuses the same
 * resolution-independent pieces — [TiledBakeEngine], [EditReplay] and
 * [ImageReencoder] — behind a small, coroutine-friendly API.
 *
 * One decode and one encode per image: the whole adjustment chain is replayed on
 * a single bitmap, then resize and the footer composite run on the result, and
 * only then is the image written.
 */
class RefraBakeRunner(private val context: Context) {

    suspend fun run(item: BatchItem, pipeline: BatchPipeline, output: BatchOutputSpec): BatchItemOutcome {
        val requestedFormat = (pipeline.format ?: output.format).ifBlank { "keep" }
        // A chain with no pixel work is a copy. Re-encoding it would throw away
        // quality for nothing; copying the bytes is both lossless and fast.
        if (canCopyBytes(pipeline, output)) {
            copyBytes(item, output)?.let { copied ->
                if (pipeline.refreshTime) refreshModifiedTime(copied.uri)
                return BatchItemOutcome.Done(describe(copied.uri, copied.displayName))
            }
        }

        val writeFormat = resolveFormat(requestedFormat, item.mimeType, item.displayName)
        val config = ImageReencoder.ReencodeConfig(
            mode = ImageReencoder.QualityMode.MANUAL,
            lossyQuality = (pipeline.quality ?: output.quality).coerceIn(1, 100),
        )
        val displayName = buildDisplayName(output.namePattern, item.displayName, writeFormat)
        val relativePath = output.relativePath.ifBlank { BatchJobParser.DEFAULT_RELATIVE_PATH }
        val adjustments = pipeline.adjustments.toList()
        val hasGeometry = adjustments.any { it.tileBehavior is TileBehavior.Geometry }

        val canStream = pipeline.resize == null &&
            pipeline.footer == null &&
            pipeline.footerTrim == null &&
            !hasGeometry &&
            (writeFormat == ImageReencoder.ImageWriteFormat.JPEG || writeFormat == ImageReencoder.ImageWriteFormat.PNG) &&
            runCatching { TiledBakeEngine.isStreamEligible(context, item.uri.toUri(), adjustments) }.getOrDefault(false)

        val written = (if (canStream) streamBake(item.uri.toUri(), adjustments, writeFormat, config, relativePath, displayName)?.let { WriteOutcome.Written(it) } else null)
            ?: bitmapBake(item.uri.toUri(), pipeline, writeFormat, config, relativePath, displayName)

        return when (written) {
            is WriteOutcome.Written -> {
                // The re-encode dropped the source's EXIF; a result must still
                // carry its capture time, camera and location, whether it stays
                // here or replaces the original later.
                runCatching { context.contentResolver.copyExifToUri(item.uri.toUri(), written.uri) }
                if (pipeline.refreshTime) {
                    refreshModifiedTime(written.uri)
                }
                BatchItemOutcome.Done(describe(written.uri, displayName))
            }
            WriteOutcome.NoFooter -> BatchItemOutcome.Skipped("no footer band detected")
            WriteOutcome.Failed -> BatchItemOutcome.Failed("failed to write the processed image")
        }
    }

    private sealed interface WriteOutcome {
        data class Written(val uri: Uri) : WriteOutcome

        object NoFooter : WriteOutcome

        object Failed : WriteOutcome
    }

    /**
     * A run whose only job is the timestamp still writes a real file, so the
     * bytes are copied instead of re-encoded. An explicit convert tool defeats
     * this path even when it says "keep": the user may have chosen a quality, and
     * that requires the encoder.
     */
    private fun canCopyBytes(pipeline: BatchPipeline, output: BatchOutputSpec): Boolean {
        val keepOutput = output.format.isBlank() || output.format.equals("keep", ignoreCase = true)
        return keepOutput && pipeline.format == null && pipeline.quality == null && !pipeline.needsPixels
    }

    /**
     * Copies [item]'s bytes into a new MediaStore row and returns its intended
     * name. `null` means the provider or the source name made a byte copy
     * impossible, so the caller can retry through the encoder.
     */
    private suspend fun copyBytes(item: BatchItem, output: BatchOutputSpec): CopiedFile? {
        val sourceName = item.displayName
        val extension = sourceName.substringAfterLast('.', "")
        val mimeType = item.mimeType
        if (extension.isEmpty() || mimeType.isNullOrBlank()) return null
        if (KNOWN_EXTENSIONS.none { extension.equals(it, ignoreCase = true) }) return null

        val displayName = buildCopyName(output.namePattern, sourceName, extension)
        val sourceUri = item.uri.toUri()
        val uri = runCatching {
            context.contentResolver.saveImageStreaming(
                mimeType = mimeType,
                relativePath = output.relativePath.ifBlank { BatchJobParser.DEFAULT_RELATIVE_PATH },
                displayName = displayName,
            ) { fd ->
                runCatching {
                    // `fd` belongs to `saveImageStreaming`, which closes it after
                    // this callback. Write through a duplicate so closing the
                    // stream does not close the caller's descriptor.
                    val wrapper = ParcelFileDescriptor.fromFd(fd)
                    val dup = try {
                        wrapper.dup()
                    } finally {
                        wrapper.detachFd()
                    }
                    ParcelFileDescriptor.AutoCloseOutputStream(dup).use { out ->
                        context.contentResolver.openInputStream(sourceUri)?.use { input ->
                            input.copyTo(out)
                        } ?: return@runCatching false
                        out.flush()
                        out.fd.sync()
                    }
                    true
                }.getOrDefault(false)
            }
        }.getOrNull()
        return uri?.let { CopiedFile(it, displayName) }
    }

    private data class CopiedFile(val uri: Uri, val displayName: String)

    private suspend fun streamBake(
        sourceUri: Uri,
        adjustments: List<Adjustment>,
        writeFormat: ImageReencoder.ImageWriteFormat,
        config: ImageReencoder.ReencodeConfig,
        relativePath: String,
        displayName: String,
    ): Uri? {
        val streamFormat = when (writeFormat) {
            ImageReencoder.ImageWriteFormat.JPEG -> TiledBakeEngine.StreamFormat.JPEG
            ImageReencoder.ImageWriteFormat.PNG -> TiledBakeEngine.StreamFormat.PNG
            else -> return null
        }
        return runCatching {
            context.contentResolver.saveImageStreaming(
                mimeType = writeFormat.mimeType,
                relativePath = relativePath,
                displayName = displayName,
            ) { fd ->
                TiledBakeEngine.bakeToStream(
                    context,
                    sourceUri,
                    adjustments,
                    streamFormat,
                    config.effectiveLossyQuality,
                    fd,
                )
            }
        }.getOrNull()
    }

    private suspend fun bitmapBake(
        sourceUri: Uri,
        pipeline: BatchPipeline,
        writeFormat: ImageReencoder.ImageWriteFormat,
        config: ImageReencoder.ReencodeConfig,
        relativePath: String,
        displayName: String,
    ): WriteOutcome {
        val source = decode(sourceUri) ?: return WriteOutcome.Failed
        var current = source
        return try {
            // A footer removal has to happen on the decoded, orientation-normal
            // pixels and before any user adjustment, so the rest of the chain
            // works on the body the removal left.
            pipeline.footerTrim?.let { spec ->
                val trimmed = trimFooter(current, spec)
                if (trimmed.bitmap !== current) {
                    if (!current.isRecycled) current.recycle()
                    current = trimmed.bitmap
                }
                if (spec.autoDetect && trimmed.removed == 0) {
                    return WriteOutcome.NoFooter
                }
            }

            val replayed = runCatching { EditReplay.replay(current, pipeline.adjustments) }.getOrNull() ?: return WriteOutcome.Failed
            if (replayed !== current) {
                if (!current.isRecycled) current.recycle()
                current = replayed
            }

            pipeline.resize?.let { spec -> current = resize(current, spec) }
            pipeline.footer?.let { spec -> current = compositeFooter(current, spec, displayName) }
            val uri = context.contentResolver.saveImageEncoded(
                bitmap = current,
                writeFormat = writeFormat,
                config = config,
                mimeType = writeFormat.mimeType,
                relativePath = relativePath,
                displayName = displayName,
            ) ?: return WriteOutcome.Failed
            WriteOutcome.Written(uri)
        } catch (_: Throwable) {
            WriteOutcome.Failed
        } finally {
            if (current !== source && !current.isRecycled) current.recycle()
            if (!source.isRecycled) source.recycle()
        }
    }

    // -- decode -----------------------------------------------------------------

    /**
     * Decodes the source and normalizes EXIF orientation.
     *
     * The editor builds its recipe on a Glide-rotated proxy, so a full-res replay
     * must start from the same orientation. [TiledBakeEngine] only accepts normal
     * orientations for the same reason; this path is the fallback that makes a
     * non-normal source behave identically instead of producing a rotated recipe.
     */
    private fun decode(uri: Uri): Bitmap? {
        val decoded = decodeWithFactory(uri)
        if (decoded != null) return applyExifOrientation(uri, decoded)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // `ImageDecoder` does not apply the EXIF orientation on its own. The
            // result's EXIF is later rewritten to NORMAL, so skipping this step
            // would bake the source's rotation into the wrong pixels for good.
            return decodeWithImageDecoder(uri)?.let { applyExifOrientation(uri, it) }
        }
        return null
    }

    private fun decodeWithFactory(uri: Uri): Bitmap? = runCatching {
        context.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it) }
    }.getOrNull()

    @RequiresApi(Build.VERSION_CODES.P)
    private fun decodeWithImageDecoder(uri: Uri): Bitmap? = runCatching {
        val source = ImageDecoder.createSource(context.contentResolver, uri)
        ImageDecoder.decodeBitmap(source) { decoder, _, _ ->
            // Pixel operations need a software bitmap; hardware bitmaps cannot be
            // read back by the adjustment chain.
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
        }
    }.getOrNull()

    private fun applyExifOrientation(uri: Uri, bitmap: Bitmap): Bitmap {
        val orientation = SafeExif.orientation(context, uri)
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.postRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.postRotate(-90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(-90f)
            else -> return bitmap
        }
        val rotated = runCatching {
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        }.getOrNull() ?: return bitmap
        if (rotated !== bitmap) bitmap.recycle()
        return rotated
    }

    // -- transforms -------------------------------------------------------------

    private fun resize(source: Bitmap, spec: ResizeSpec): Bitmap {
        val maxLongEdge = spec.maxLongEdge
        val percent = spec.percent
        val width: Int
        val height: Int
        when {
            maxLongEdge != null -> {
                val scale = maxLongEdge.toFloat() / max(source.width, source.height)
                if (scale >= 1f) return source
                width = (source.width * scale).roundToInt()
                height = (source.height * scale).roundToInt()
            }
            percent != null -> {
                width = source.width * percent / 100
                height = source.height * percent / 100
            }
            else -> return source
        }
        val scaled = runCatching {
            Bitmap.createScaledBitmap(source, max(1, width), max(1, height), true)
        }.getOrNull() ?: return source
        if (scaled !== source) source.recycle()
        return scaled
    }

    /**
     * Appends (or prepends) a solid band carrying [fileName] or a custom label.
     *
     * The source pixels are copied unchanged; only the canvas grows. The text is
     * centred and shrinks until it fits, because file names have no length limit.
     */
    private fun compositeFooter(source: Bitmap, spec: FooterSpec, fileName: String): Bitmap {
        val bandHeight = max(1, (source.height * spec.bandHeightPercent / 100f).roundToInt())
        val output = Bitmap.createBitmap(source.width, source.height + bandHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        canvas.drawColor(spec.background)

        val sourceTop = if (spec.atTop) bandHeight else 0
        canvas.drawBitmap(source, 0f, sourceTop.toFloat(), null)

        val bandTop = if (spec.atTop) 0 else source.height
        val bandPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = spec.background
            style = Paint.Style.FILL
        }
        canvas.drawRect(Rect(0, bandTop, source.width, bandTop + bandHeight), bandPaint)

        val label = spec.text?.takeIf { it.isNotBlank() }
            ?: if (spec.includeExtension) fileName else stripKnownExtension(fileName)
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = spec.foreground
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        var textSize = bandHeight * (spec.textSizePercent / 100f)
        textPaint.textSize = textSize
        val maxWidth = source.width * 0.94f
        while (textSize > 8f && textPaint.measureText(label) > maxWidth) {
            textSize -= 1f
            textPaint.textSize = textSize
        }
        val metrics = textPaint.fontMetrics
        val baseline = bandTop + bandHeight / 2f - (metrics.ascent + metrics.descent) / 2f
        canvas.drawText(label, source.width / 2f, baseline, textPaint)

        source.recycle()
        return output
    }

    private fun stripKnownExtension(name: String): String {
        val dot = name.lastIndexOf('.')
        if (dot <= 0 || dot == name.length - 1) return name
        val extension = name.substring(dot + 1).lowercase(Locale.US)
        return if (KNOWN_EXTENSIONS.contains(extension)) name.substring(0, dot) else name
    }

    // -- footer removal ---------------------------------------------------------

    private data class TrimResult(val bitmap: Bitmap, val removed: Int)

    /**
     * Crops the solid band a footer left. Each image is measured on its own, so
     * a batch with different band heights and colours is handled image by image;
     * an image whose band is not detected is reported as skipped instead of
     * being written again unchanged.
     */
    private fun trimFooter(source: Bitmap, spec: FooterTrimSpec): TrimResult {
        var current = source
        var removed = 0
        val edges = when (spec.edge) {
            FooterTrimEdge.BOTTOM -> listOf(false)
            FooterTrimEdge.TOP -> listOf(true)
            FooterTrimEdge.BOTH -> listOf(false, true)
        }
        for (atTop in edges) {
            val band = if (spec.autoDetect) {
                FooterBandDetector.detect(
                    width = current.width,
                    height = current.height,
                    readRow = { y, out -> current.getPixels(out, 0, current.width, 0, y, current.width, 1) },
                    atTop = atTop,
                    tolerancePercent = spec.tolerancePercent,
                )
            } else {
                FooterBandDetector.fixedBand(current.height, spec.heightPercent)
            }
            if (band == null || band <= 0 || band >= current.height - 1) continue
            val cropped = runCatching {
                if (atTop) {
                    Bitmap.createBitmap(current, 0, band, current.width, current.height - band)
                } else {
                    Bitmap.createBitmap(current, 0, 0, current.width, current.height - band)
                }
            }.getOrNull() ?: continue
            if (cropped !== current) current.recycle()
            current = cropped
            removed++
        }
        return TrimResult(current, removed)
    }

    // -- output -----------------------------------------------------------------

    private fun resolveFormat(requested: String, mimeType: String?, displayName: String): ImageReencoder.ImageWriteFormat {
        return when (requested.lowercase(Locale.US)) {
            "jpeg", "jpg" -> ImageReencoder.ImageWriteFormat.JPEG
            "png" -> ImageReencoder.ImageWriteFormat.PNG
            "webp" -> ImageReencoder.ImageWriteFormat.WEBP_LOSSY
            "heic" -> ImageReencoder.ImageWriteFormat.HEIC
            "avif" -> ImageReencoder.ImageWriteFormat.AVIF
            "jxl" -> ImageReencoder.ImageWriteFormat.JXL
            else -> ImageReencoder.formatForMime(mimeType, displayName) ?: ImageReencoder.ImageWriteFormat.PNG
        }
    }

    private fun applyNamePattern(pattern: String, base: String): String {
        val date = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
        return pattern.replace("{name}", base).replace("{date}", date).ifBlank { base }
    }

    private fun buildDisplayName(pattern: String, sourceName: String, format: ImageReencoder.ImageWriteFormat): String {
        val base = sourceName.substringBeforeLast('.', sourceName).ifBlank { "batch" }
        val name = applyNamePattern(pattern, base)
        // A dot anywhere is not an extension: `2024.05.vacation` used to be left
        // without one. Only a known image extension at the end counts.
        val lower = name.lowercase(Locale.US)
        return if (KNOWN_EXTENSIONS.any { lower.endsWith(".$it") }) name else "$name.${format.fileExtension}"
    }

    private fun buildCopyName(pattern: String, sourceName: String, extension: String): String {
        val base = sourceName.substringBeforeLast('.', sourceName).ifBlank { "batch" }
        val name = applyNamePattern(pattern, base)
        val lower = name.lowercase(Locale.US)
        return if (KNOWN_EXTENSIONS.any { lower.endsWith(".$it") }) name else "$name.$extension"
    }

    /**
     * Reads the written row back, so the result is recorded with the name, path
     * and size the MediaStore actually assigned (a duplicate name gets a suffix).
     */
    private fun describe(uri: Uri, fallbackName: String): BatchOutputFile {
        var name = fallbackName
        var path = ""
        var size = 0L
        var mime = ""
        // The row exists before the provider has filled SIZE/DATA. Read it back a
        // few times so a fresh result is not recorded as a 0-byte, pathless file.
        for (attempt in 0 until DESCRIBE_ATTEMPTS) {
            runCatching {
                context.contentResolver.query(
                    uri,
                    arrayOf(
                        MediaStore.MediaColumns.DISPLAY_NAME,
                        MediaStore.MediaColumns.DATA,
                        MediaStore.MediaColumns.SIZE,
                        MediaStore.MediaColumns.MIME_TYPE,
                    ),
                    null,
                    null,
                    null,
                )?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        name = cursor.getString(0) ?: name
                        path = cursor.getString(1) ?: ""
                        size = if (cursor.isNull(2)) 0L else cursor.getLong(2)
                        mime = cursor.getString(3) ?: ""
                    }
                }
            }
            if (path.isNotEmpty() && size > 0) break
            if (attempt < DESCRIBE_ATTEMPTS - 1) Thread.sleep(DESCRIBE_RETRY_MILLIS)
        }
        return BatchOutputFile(
            uri = uri.toString(),
            path = path,
            displayName = name,
            sizeBytes = size,
            mimeType = mime,
        )
    }

    /**
     * Makes the copy the newest file in the MediaStore, for other apps.
     *
     * A wallpaper, chat or avatar picker that lists the newest page first then
     * shows the copy without scrolling, even when the photo itself is old. Only
     * the modified column is touched: the capture date and EXIF stay as they
     * were, so provenance is intact. Some providers inherit the source's dates
     * when bytes are streamed into a new row, so the timestamp is written
     * explicitly rather than assumed.
     */
    private fun refreshModifiedTime(uri: Uri) {
        val now = System.currentTimeMillis() / 1000L
        runCatching {
            context.contentResolver.update(
                uri,
                ContentValues().apply { put(MediaStore.MediaColumns.DATE_MODIFIED, now) },
                null,
                null,
            )
        }
    }

    companion object {
        private const val DESCRIBE_ATTEMPTS = 3
        private const val DESCRIBE_RETRY_MILLIS = 50L

        /** Extensions a result name may already end with, so none is appended twice. */
        private val KNOWN_EXTENSIONS = setOf("jpg", "jpeg", "png", "webp", "heic", "heif", "avif", "jxl", "bmp", "gif", "tif", "tiff", "dng")
    }
}
