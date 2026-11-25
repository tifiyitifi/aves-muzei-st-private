package deckers.thibault.aves.features.batch

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Finds the solid band a filename footer adds, scanning inward from one edge.
 *
 * The band a footer leaves is `background -> text -> background -> content`, so
 * a band row is almost entirely one colour while the centred text rows carry a
 * small fraction of contrasting pixels. Requiring that text signature is what
 * keeps a plain white border, a letterbox or a white wall from being cropped:
 * the detector answers `null` instead of guessing.
 *
 * Detection is per image: two photos in one run may have bands of different
 * colours and heights. [tolerancePercent] is the colour distance that still
 * counts as the band, so a footer that was uploaded and saved again (soft text
 * edges, compression noise) is still recognised.
 *
 * The row access is a lambda so JVM tests can feed synthetic rows without a
 * `Bitmap`; production passes `Bitmap.getPixels`.
 */
object FooterBandDetector {
    /** Horizontal samples per row: enough for statistics, cheap on 50 MP images. */
    private const val SAMPLE_TARGET = 256

    /** A band row is background plus at most this share of label pixels. */
    private const val BAND_MAX_OFF_RATIO = 0.30f

    /** A band that is thicker than this is a border or the picture itself. */
    private const val MAX_BAND_PERCENT = 40

    /** Ignore a one-pixel seam; a real footer is thicker than half a percent. */
    private const val MIN_BAND_PERCENT = 0.5f

    /** A row needs at least this share of contrasting pixels to count as text. */
    private const val TEXT_MIN_RATIO = 0.005f

    /** The label is centred; a block hugging one side is picture content. */
    private const val TEXT_CENTER_TOLERANCE = 0.15f

    /** A long caption may fill almost the row; a full-width block is content. */
    private const val TEXT_MAX_WIDTH = 0.96f

    /** Rows of the edge used to read the band colour. */
    private const val REFERENCE_ROWS = 3

    /**
     * Height of the band at [atTop], or `null` when there is no text footer.
     */
    fun detect(
        width: Int,
        height: Int,
        readRow: (y: Int, out: IntArray) -> Unit,
        atTop: Boolean,
        tolerancePercent: Int,
    ): Int? {
        if (width <= 0 || height <= 0) return null

        val step = max(1, width / SAMPLE_TARGET)
        val sampleCount = (width + step - 1) / step
        if (sampleCount < 8) return null

        val tolerance = (tolerancePercent.coerceIn(0, 50) * 255 / 100)
        val maxBand = max(1, height * MAX_BAND_PERCENT / 100)
        val minBand = max(4, (height * MIN_BAND_PERCENT / 100f).roundToInt())
        if (maxBand <= minBand) return null

        val row = IntArray(width)
        val reference = readBandColor(height, atTop, REFERENCE_ROWS, step, sampleCount, readRow, row) ?: return null

        var bandRows = 0
        var textRows = 0
        var offTotal = 0
        var minOffX = Int.MAX_VALUE
        var maxOffX = -1
        var minOffY = Int.MAX_VALUE
        var maxOffY = -1

        for (i in 0 until maxBand) {
            val y = if (atTop) i else height - 1 - i
            readRow(y, row)

            var off = 0
            var rowMinX = Int.MAX_VALUE
            var rowMaxX = -1
            var sample = 0
            var x = 0
            while (x < width) {
                if (!isBandColor(row[x], reference, tolerance)) {
                    off++
                    if (sample < rowMinX) rowMinX = sample
                    if (sample > rowMaxX) rowMaxX = sample
                }
                x += step
                sample++
            }

            // The label rows are part of the band: a row stops the scan only
            // when it is no longer mostly the band colour.
            val offRatio = off.toFloat() / sampleCount
            if (offRatio > BAND_MAX_OFF_RATIO) break
            bandRows = i + 1

            if (off > 0 && offRatio >= TEXT_MIN_RATIO) {
                textRows++
                offTotal += off
                if (rowMinX < minOffX) minOffX = rowMinX
                if (rowMaxX > maxOffX) maxOffX = rowMaxX
                if (i < minOffY) minOffY = i
                if (i > maxOffY) maxOffY = i
            }
        }

        if (bandRows < minBand || bandRows > maxBand) return null
        if (textRows == 0 || offTotal < 4) return null
        if (minOffX > maxOffX) return null
        // A single contrasting row is noise; a label has some height.
        if (maxOffY <= minOffY) return null

        val textWidth = maxOffX - minOffX + 1
        if (textWidth > sampleCount * TEXT_MAX_WIDTH) return null
        val textCenter = (minOffX + maxOffX) / 2f
        val rowCenter = (sampleCount - 1) / 2f
        if (abs(textCenter - rowCenter) > sampleCount * TEXT_CENTER_TOLERANCE) return null

        return bandRows
    }

    /**
     * Band height in pixels for the manual mode, using the same percentage
     * meaning as the footer tool: the band relative to the body left behind.
     */
    fun fixedBand(height: Int, heightPercent: Int): Int {
        val percent = heightPercent.coerceIn(1, 40)
        return max(1, height * percent / (100 + percent))
    }

    private class BandColor(val r: Int, val g: Int, val b: Int)

    /**
     * Median colour of the outermost rows. The text is a minority, so the
     * median lands on the band background even on a row that carries pixels of
     * the label.
     */
    private fun readBandColor(
        height: Int,
        atTop: Boolean,
        rows: Int,
        step: Int,
        sampleCount: Int,
        readRow: (y: Int, out: IntArray) -> Unit,
        row: IntArray,
    ): BandColor? {
        val count = minOf(rows, height) * sampleCount
        if (count <= 0) return null
        val reds = IntArray(count)
        val greens = IntArray(count)
        val blues = IntArray(count)
        var index = 0
        for (i in 0 until minOf(rows, height)) {
            val y = if (atTop) i else height - 1 - i
            readRow(y, row)
            var x = 0
            while (x < row.size) {
                val color = row[x]
                reds[index] = (color shr 16) and 0xFF
                greens[index] = (color shr 8) and 0xFF
                blues[index] = color and 0xFF
                index++
                x += step
            }
        }
        if (index < 8) return null
        return BandColor(
            r = median(reds, index),
            g = median(greens, index),
            b = median(blues, index),
        )
    }

    private fun median(values: IntArray, count: Int): Int {
        val sorted = values.copyOf(count)
        sorted.sort()
        return sorted[count / 2]
    }

    private fun isBandColor(color: Int, band: BandColor, tolerance: Int): Boolean {
        val dr = abs(((color shr 16) and 0xFF) - band.r)
        val dg = abs(((color shr 8) and 0xFF) - band.g)
        val db = abs((color and 0xFF) - band.b)
        return max(dr, max(dg, db)) <= tolerance
    }
}
