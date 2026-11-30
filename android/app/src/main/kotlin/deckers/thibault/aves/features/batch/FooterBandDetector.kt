package deckers.thibault.aves.features.batch

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Finds the solid band a filename footer adds, scanning inward from one edge.
 *
 * The band a footer leaves is `blank -> label -> blank -> picture`, where the
 * label may wrap to several lines separated by blank rows. Blank rows belong to
 * the band; a continuous ink run no taller than a label line is a line of the
 * label; a taller run, or a row that is mostly ink, is the picture and ends the
 * band. A label must start after a blank edge, be centred, and be followed by a
 * blank row inside the band, so a scan that was cut through its own label
 * answers `null` instead of cropping half of it. A single contiguous ink run
 * wider than a solid-block ceiling is picture content, not text.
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

    /**
     * A row this close to the band colour is blank band, not label ink.
     *
     * Keeping this low matters for a short label on a wide image: a one-letter
     * name can cover less than 5% of the row, and a higher floor would read the
     * whole line as blank. Compression noise still stays below half a percent.
     */
    private const val BAND_BLANK_MAX_OFF_RATIO = 0.005f

    /** A row with more ink than this is picture content, not a label line. */
    private const val CONTENT_MAX_OFF_RATIO = 0.60f

    /**
     * A single contiguous ink run wider than this is a solid block, not text.
     *
     * Dense text can cover most of a row, but its glyphs leave gaps; a solid bar
     * is one run. Measured in full pixels, not samples, so a fine gap is never
     * skipped by the sampling step.
     */
    private const val MAX_SOLID_RUN_RATIO = 0.30f

    /** A band that is thicker than this is a border or the picture itself. */
    private const val MAX_BAND_PERCENT = 40

    /** Ignore a one-pixel seam; a real footer is thicker than half a percent. */
    private const val MIN_BAND_PERCENT = 0.5f

    /** A taller continuous ink run is the picture, not another line of the label. */
    const val DEFAULT_LABEL_LINE_PERCENT = 10

    /** The label-line setting the editor offers: never below half a footer band. */
    const val MIN_LABEL_LINE_PERCENT = 5

    /** Above this a "label line" would be a slice of the picture. */
    const val MAX_LABEL_LINE_PERCENT = 40

    /** The label is centred; a block hugging one side is picture content. */
    private const val TEXT_CENTER_TOLERANCE = 0.15f

    /** A long caption may fill almost the row; a full-width block is content. */
    private const val TEXT_MAX_WIDTH = 0.96f

    /** Rows of the edge used to read the band colour. */
    private const val REFERENCE_ROWS = 3

    /**
     * Height of the band at [atTop], or `null` when there is no text footer.
     *
     * [maxLabelLinePercent] is the tallest a single line of label text may be,
     * as a percentage of the image height. A run of ink taller than that is the
     * picture, which is what lets several label lines read as one band while a
     * low-contrast picture edge still ends it.
     */
    fun detect(
        width: Int,
        height: Int,
        readRow: (y: Int, out: IntArray) -> Unit,
        atTop: Boolean,
        tolerancePercent: Int,
        maxLabelLinePercent: Int = DEFAULT_LABEL_LINE_PERCENT,
    ): Int? {
        if (width <= 0 || height <= 0) return null

        val step = max(1, width / SAMPLE_TARGET)
        val sampleCount = (width + step - 1) / step
        if (sampleCount < 8) return null

        val tolerance = (tolerancePercent.coerceIn(0, 50) * 255 / 100)
        val maxBand = max(1, height * MAX_BAND_PERCENT / 100)
        val minBand = max(4, (height * MIN_BAND_PERCENT / 100f).roundToInt())
        if (maxBand <= minBand) return null

        val labelLinePercent = maxLabelLinePercent.coerceIn(MIN_LABEL_LINE_PERCENT, MAX_LABEL_LINE_PERCENT)
        val maxLabelRun = max(2, height * labelLinePercent / 100)

        val row = IntArray(width)
        val reference = readBandColor(height, atTop, REFERENCE_ROWS, step, sampleCount, readRow, row) ?: return null

        var bandRows = 0
        var labelSeen = false
        var labelRows = 0
        var labelOffTotal = 0
        var labelMinX = Int.MAX_VALUE
        var labelMaxX = -1
        var labelMinY = Int.MAX_VALUE
        var labelMaxY = -1
        var labelLongestSolidRun = 0

        // One ink run is measured on its own until it closes, because a run can
        // turn out to be the picture rather than another line of the label.
        var runStart = -1
        var runRows = 0
        var runOffTotal = 0
        var runMinX = Int.MAX_VALUE
        var runMaxX = -1
        var runLongestSolidRun = 0

        fun closeRun() {
            if (runRows == 0) return
            labelSeen = true
            labelRows += runRows
            labelOffTotal += runOffTotal
            if (runMinX < labelMinX) labelMinX = runMinX
            if (runMaxX > labelMaxX) labelMaxX = runMaxX
            if (runStart < labelMinY) labelMinY = runStart
            if (runStart + runRows - 1 > labelMaxY) labelMaxY = runStart + runRows - 1
            if (runLongestSolidRun > labelLongestSolidRun) labelLongestSolidRun = runLongestSolidRun
            runStart = -1
            runRows = 0
            runOffTotal = 0
            runMinX = Int.MAX_VALUE
            runMaxX = -1
            runLongestSolidRun = 0
        }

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

            val offRatio = off.toFloat() / sampleCount
            if (offRatio <= BAND_BLANK_MAX_OFF_RATIO) {
                // Blank rows belong to the band and end a label line.
                closeRun()
                bandRows = i + 1
                continue
            }
            if (offRatio > CONTENT_MAX_OFF_RATIO) {
                // A mostly-ink row inside a label run cannot be told from a
                // thick glyph; answer "no footer" rather than crop half a label.
                if (runRows > 0) return null
                break
            }

            if (runRows == 0) runStart = i
            runRows++
            runOffTotal += off
            if (rowMinX < runMinX) runMinX = rowMinX
            if (rowMaxX > runMaxX) runMaxX = rowMaxX
            val solidRun = longestOffRun(row, reference, tolerance)
            if (solidRun > runLongestSolidRun) runLongestSolidRun = solidRun
            if (runRows > maxLabelRun) {
                // A continuous block taller than a label line is the picture:
                // the band ends where the block started.
                bandRows = runStart
                runStart = -1
                runRows = 0
                runLongestSolidRun = 0
                break
            }
            bandRows = i + 1
        }
        closeRun()

        if (bandRows < minBand || bandRows > maxBand) return null
        if (!labelSeen || labelRows < 2 || labelOffTotal < 4) return null
        if (labelMinX > labelMaxX) return null
        // The band starts with a blank margin: a centred block flush with the
        // edge is picture content, not the footer the tool draws.
        if (labelMinY <= 0) return null
        // The label sits inside the band, not on the picture edge: a scan cut
        // through its label leaves no blank row behind it, so it is rejected.
        if (labelMaxY >= bandRows - 1) return null
        // A dense line of text still has glyph gaps; one wide solid run is a
        // picture block that happens to sit in the band's colour.
        if (labelLongestSolidRun > width * MAX_SOLID_RUN_RATIO) return null

        val textWidth = labelMaxX - labelMinX + 1
        if (textWidth > sampleCount * TEXT_MAX_WIDTH) return null
        val textCenter = (labelMinX + labelMaxX) / 2f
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

    /** Longest contiguous run of non-band pixels in [row], in full pixels. */
    private fun longestOffRun(row: IntArray, band: BandColor, tolerance: Int): Int {
        var longest = 0
        var current = 0
        for (color in row) {
            if (isBandColor(color, band, tolerance)) {
                current = 0
            } else {
                current++
                if (current > longest) longest = current
            }
        }
        return longest
    }

    private fun isBandColor(color: Int, band: BandColor, tolerance: Int): Boolean {
        val dr = abs(((color shr 16) and 0xFF) - band.r)
        val dg = abs(((color shr 8) and 0xFF) - band.g)
        val db = abs((color and 0xFF) - band.b)
        return max(dr, max(dg, db)) <= tolerance
    }
}
