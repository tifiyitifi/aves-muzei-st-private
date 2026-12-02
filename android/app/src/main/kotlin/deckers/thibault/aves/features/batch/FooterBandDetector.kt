package deckers.thibault.aves.features.batch

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Finds the solid band a filename band adds, scanning inward from one edge.
 *
 * The band is `padding -> label -> padding -> picture`, where the label may wrap
 * to several lines separated by blank rows. Blank lines belong to the band; a
 * continuous ink run no taller than a label line is a line of the label; a taller
 * run, or a line that is mostly ink, is the picture and ends the band.
 *
 * Detection works on one axis only: top/bottom scan rows, left/right scan
 * columns. The caller supplies the line accessor, so the same rules serve a
 * horizontal footer and a rotated side band. A label must be centred and be
 * followed by a blank line inside the band; a scan that was cut through its own
 * label answers `null` instead of cropping half of it.
 *
 * The outer padding is optional. A label that starts at the image edge is still
 * a footer when it carries glyph gaps: a solid block flush with the edge is
 * picture content, a line of text is not. This is what lets a band be removed
 * after an earlier crop already consumed its outer margin.
 *
 * Detection is per image: two photos in one run may have bands of different
 * colours and heights. [tolerancePercent] is the colour distance that still
 * counts as the band, so a footer that was uploaded and saved again (soft text
 * edges, compression noise) is still recognised.
 *
 * The line access is a lambda so JVM tests can feed synthetic lines without a
 * `Bitmap`; production passes `Bitmap.getPixels`.
 */
object FooterBandDetector {
    /** Horizontal samples per line: enough for statistics, cheap on 50 MP images. */
    private const val SAMPLE_TARGET = 256

    /**
     * A line this close to the band colour is blank band, not label ink.
     *
     * Keeping this low matters for a short label on a wide image: a one-letter
     * name can cover less than 5% of the row, and a higher floor would read the
     * whole line as blank. Compression noise still stays below half a percent.
     */
    private const val BAND_BLANK_MAX_OFF_RATIO = 0.005f

    /** A line with more ink than this is picture content, not a label line. */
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

    /** Lines of the edge used to read the band colour. */
    private const val REFERENCE_ROWS = 3

    /**
     * Distance of the band at [atFarEdge], or `null` when there is no text band.
     *
     * [lineCount] is the inward dimension (height for rows, width for columns)
     * and [lineLength] the dimension along the edge (width for rows, height for
     * columns). [maxLabelLinePercent] is the tallest a single line of label text
     * may be, as a percentage of [lineCount]. A run of ink taller than that is
     * the picture, which is what lets several label lines read as one band while
     * a low-contrast picture edge still ends it.
     */
    fun detect(
        lineCount: Int,
        lineLength: Int,
        readLine: (index: Int, out: IntArray) -> Unit,
        atFarEdge: Boolean,
        tolerancePercent: Int,
        maxLabelLinePercent: Int = DEFAULT_LABEL_LINE_PERCENT,
    ): Int? {
        if (lineCount <= 0 || lineLength <= 0) return null

        val step = max(1, lineLength / SAMPLE_TARGET)
        val sampleCount = (lineLength + step - 1) / step
        if (sampleCount < 8) return null

        val tolerance = (tolerancePercent.coerceIn(0, 50) * 255 / 100)
        val maxBand = max(1, lineCount * MAX_BAND_PERCENT / 100)
        val minBand = max(4, (lineCount * MIN_BAND_PERCENT / 100f).roundToInt())
        if (maxBand <= minBand) return null

        val labelLinePercent = maxLabelLinePercent.coerceIn(MIN_LABEL_LINE_PERCENT, MAX_LABEL_LINE_PERCENT)
        val maxLabelRun = max(2, lineCount * labelLinePercent / 100)

        val line = IntArray(lineLength)
        val reference = readBandColor(lineCount, atFarEdge, REFERENCE_ROWS, step, sampleCount, readLine, line) ?: return null

        var bandLines = 0
        var labelSeen = false
        var labelLines = 0
        var labelOffTotal = 0
        var labelMinX = Int.MAX_VALUE
        var labelMaxX = -1
        var labelMinLine = Int.MAX_VALUE
        var labelMaxLine = -1
        var labelLongestSolidRun = 0
        var labelMaxLineRuns = 0

        // One ink run is measured on its own until it closes, because a run can
        // turn out to be the picture rather than another line of the label.
        var runStart = -1
        var runLines = 0
        var runOffTotal = 0
        var runMinX = Int.MAX_VALUE
        var runMaxX = -1
        var runLongestSolidRun = 0
        var runMaxLineRuns = 0

        fun closeRun() {
            if (runLines == 0) return
            labelSeen = true
            labelLines += runLines
            labelOffTotal += runOffTotal
            if (runMinX < labelMinX) labelMinX = runMinX
            if (runMaxX > labelMaxX) labelMaxX = runMaxX
            if (runStart < labelMinLine) labelMinLine = runStart
            if (runStart + runLines - 1 > labelMaxLine) labelMaxLine = runStart + runLines - 1
            if (runLongestSolidRun > labelLongestSolidRun) labelLongestSolidRun = runLongestSolidRun
            if (runMaxLineRuns > labelMaxLineRuns) labelMaxLineRuns = runMaxLineRuns
            runStart = -1
            runLines = 0
            runOffTotal = 0
            runMinX = Int.MAX_VALUE
            runMaxX = -1
            runLongestSolidRun = 0
            runMaxLineRuns = 0
        }

        for (i in 0 until maxBand) {
            val index = if (atFarEdge) i else lineCount - 1 - i
            readLine(index, line)

            var off = 0
            var minX = Int.MAX_VALUE
            var maxX = -1
            var sample = 0
            var x = 0
            while (x < lineLength) {
                if (!isBandColor(line[x], reference, tolerance)) {
                    off++
                    if (sample < minX) minX = sample
                    if (sample > maxX) maxX = sample
                }
                x += step
                sample++
            }

            val offRatio = off.toFloat() / sampleCount
            if (offRatio <= BAND_BLANK_MAX_OFF_RATIO) {
                // Blank lines belong to the band and end a label line.
                closeRun()
                bandLines = i + 1
                continue
            }
            if (offRatio > CONTENT_MAX_OFF_RATIO) {
                // A mostly-ink line inside a label run cannot be told from a
                // thick glyph; answer "no band" rather than crop half a label.
                if (runLines > 0) return null
                break
            }

            if (runLines == 0) runStart = i
            runLines++
            runOffTotal += off
            if (minX < runMinX) runMinX = minX
            if (maxX > runMaxX) runMaxX = maxX
            val (solidRun, lineRuns) = offRuns(line, reference, tolerance)
            if (solidRun > runLongestSolidRun) runLongestSolidRun = solidRun
            if (lineRuns > runMaxLineRuns) runMaxLineRuns = lineRuns
            if (runLines > maxLabelRun) {
                // A continuous block taller than a label line is the picture:
                // the band ends where the block started.
                bandLines = runStart
                runStart = -1
                runLines = 0
                runLongestSolidRun = 0
                runMaxLineRuns = 0
                break
            }
            bandLines = i + 1
        }
        closeRun()

        if (bandLines < minBand || bandLines > maxBand) return null
        if (!labelSeen || labelLines < 2 || labelOffTotal < 4) return null
        if (labelMinX > labelMaxX) return null
        // The band ends inside the band, not on the picture edge: a scan cut
        // through its label leaves no blank line behind it, so it is rejected.
        if (labelMaxLine >= bandLines - 1) return null
        // A dense line of text still has glyph gaps; one wide solid run is a
        // picture block that happens to sit in the band's colour.
        if (labelLongestSolidRun > lineLength * MAX_SOLID_RUN_RATIO) return null
        // A label may start at the edge, but only when it reads as text: a solid
        // block flush with the edge is picture content, not a cropped footer.
        if (labelMinLine == 0 && labelMaxLineRuns < 2) return null

        val textWidth = labelMaxX - labelMinX + 1
        if (textWidth > sampleCount * TEXT_MAX_WIDTH) return null
        val textCenter = (labelMinX + labelMaxX) / 2f
        val lineCenter = (sampleCount - 1) / 2f
        if (abs(textCenter - lineCenter) > sampleCount * TEXT_CENTER_TOLERANCE) return null

        return bandLines
    }

    /**
     * Band thickness in pixels for the manual mode, using the same percentage
     * meaning as the band tool: the band relative to the body left behind.
     */
    fun fixedBand(dimension: Int, percent: Int): Int {
        val clamped = percent.coerceIn(1, 40)
        return max(1, dimension * clamped / (100 + clamped))
    }

    private class BandColor(val r: Int, val g: Int, val b: Int)

    /**
     * Median colour of the outermost lines. The text is a minority, so the
     * median lands on the band background even on a line that carries pixels of
     * the label.
     */
    private fun readBandColor(
        lineCount: Int,
        atFarEdge: Boolean,
        lines: Int,
        step: Int,
        sampleCount: Int,
        readLine: (index: Int, out: IntArray) -> Unit,
        line: IntArray,
    ): BandColor? {
        val count = minOf(lines, lineCount) * sampleCount
        if (count <= 0) return null
        val reds = IntArray(count)
        val greens = IntArray(count)
        val blues = IntArray(count)
        var index = 0
        for (i in 0 until minOf(lines, lineCount)) {
            val lineIndex = if (atFarEdge) i else lineCount - 1 - i
            readLine(lineIndex, line)
            var x = 0
            while (x < line.size) {
                val color = line[x]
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

    /**
     * Longest contiguous run of non-band pixels and how many separate runs the
     * line carries, both in full pixels.
     *
     * The longest run rejects a solid block; the run count distinguishes a line
     * of glyphs from that block when the label has no outer padding.
     */
    private fun offRuns(line: IntArray, band: BandColor, tolerance: Int): Pair<Int, Int> {
        var longest = 0
        var current = 0
        var runs = 0
        for (color in line) {
            if (isBandColor(color, band, tolerance)) {
                if (current > 0) runs++
                current = 0
            } else {
                current++
                if (current > longest) longest = current
            }
        }
        if (current > 0) runs++
        return longest to runs
    }

    private fun isBandColor(color: Int, band: BandColor, tolerance: Int): Boolean {
        val dr = abs(((color shr 16) and 0xFF) - band.r)
        val dg = abs(((color shr 8) and 0xFF) - band.g)
        val db = abs((color and 0xFF) - band.b)
        return max(dr, max(dg, db)) <= tolerance
    }
}
