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

package deckers.thibault.aves.features.batch

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

/**
 * The decisions a band removal makes without the user: what counts as the band,
 * when a plain edge is not one, and how the manual percentage inverts the band
 * tool. A wrong answer crops real pixels, so every case is a plain line buffer
 * here rather than a device-only check.
 *
 * The same detector serves rows (top/bottom) and columns (left/right); the
 * `detectColumns` helper covers the rotated side bands the band tool can add.
 */
class FooterBandDetectorTest {
    private val white = 0xFFFFFFFF.toInt()
    private val black = 0xFF000000.toInt()
    private val photo = 0xFF3366AA.toInt()

    private class Rows(val width: Int, val height: Int, val pixels: IntArray) {
        fun read(y: Int, out: IntArray) = pixels.copyInto(out, 0, y * width, (y + 1) * width)

        fun readColumn(x: Int, out: IntArray) {
            for (y in 0 until height) {
                out[y] = pixels[y * width + x]
            }
        }
    }

    private fun image(width: Int, height: Int, pixel: (x: Int, y: Int) -> Int) = Rows(
        width = width,
        height = height,
        pixels = IntArray(width * height) { index -> pixel(index % width, index / width) },
    )

    private fun detect(rows: Rows, atFarEdge: Boolean = false, tolerance: Int = 8, maxLabelLinePercent: Int = FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT): Int? = FooterBandDetector.detect(
        lineCount = rows.height,
        lineLength = rows.width,
        readLine = rows::read,
        atFarEdge = atFarEdge,
        tolerancePercent = tolerance,
        maxLabelLinePercent = maxLabelLinePercent,
    )

    private fun detectColumns(rows: Rows, atFarEdge: Boolean = false, tolerance: Int = 8, maxLabelLinePercent: Int = FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT): Int? = FooterBandDetector.detect(
        lineCount = rows.width,
        lineLength = rows.height,
        readLine = rows::readColumn,
        atFarEdge = atFarEdge,
        tolerancePercent = tolerance,
        maxLabelLinePercent = maxLabelLinePercent,
    )

    /** A 40 px band at the requested edge with a centred 100 px label. */
    private fun labelledBand(width: Int, height: Int, atTop: Boolean, band: Int = 40, bandColor: Int = white): Rows {
        val bandStart = if (atTop) 0 else height - band
        val bandEnd = if (atTop) band else height
        val textCenter = bandStart + band / 2
        return image(width, height) { x, y ->
            when {
                y < bandStart || y >= bandEnd -> photo
                x in (width / 2 - 50) until (width / 2 + 50) && y in (textCenter - 3)..(textCenter + 3) -> black
                else -> bandColor
            }
        }
    }

    /**
     * A rotated label on a side band: a vertical bar at the band centre. A
     * side band reads columns, so this is the shape a 90-degree label makes.
     */
    private fun labelledSideBand(width: Int, height: Int, atLeft: Boolean, band: Int = 40, bandColor: Int = white): Rows {
        val bandStart = if (atLeft) 0 else width - band
        val bandEnd = if (atLeft) band else width
        val textCenter = bandStart + band / 2
        return image(width, height) { x, y ->
            when {
                x < bandStart || x >= bandEnd -> photo
                y in (height / 2 - 50) until (height / 2 + 50) && x in (textCenter - 3)..(textCenter + 3) -> black
                else -> bandColor
            }
        }
    }

    @Test
    fun `a bottom band with a centred label is detected`() {
        assertEquals(40, detect(labelledBand(400, 500, atTop = false)))
    }

    @Test
    fun `a top band with a centred label is detected`() {
        assertEquals(40, detect(labelledBand(400, 500, atTop = true), atFarEdge = true))
    }

    @Test
    fun `a left band with a rotated label is detected`() {
        assertEquals(40, detectColumns(labelledSideBand(400, 500, atLeft = true), atFarEdge = true))
    }

    @Test
    fun `a right band with a rotated label is detected`() {
        assertEquals(40, detectColumns(labelledSideBand(400, 500, atLeft = false), atFarEdge = false))
    }

    @Test
    fun `a plain white edge without a label is not a footer`() {
        val rows = image(400, 500) { _, y -> if (y >= 460) white else photo }
        assertNull(detect(rows))
    }

    @Test
    fun `a band whose label hugs one side is picture content`() {
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y in 476..481 && x in 0..99 -> black
                else -> white
            }
        }
        assertNull(detect(rows))
    }

    @Test
    fun `a long label that fills most of the row is still a footer`() {
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                // A wide label is sparse glyphs, not a solid block.
                x in 10..389 && (x - 10) % 5 == 0 && y in 477..483 -> black
                else -> white
            }
        }
        assertEquals(40, detect(rows))
    }

    @Test
    fun `a dense label still removes the whole band`() {
        // A real file name covers 45% of the row, and the tips of its glyphs are
        // sparser still: the sparse/full pattern used to pass the text signature
        // while the scan stopped at the first dense row, cropping only the blank
        // margin below the text.
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y in 488..489 && x in 197..201 -> black
                y in 476..487 && x in 20..379 && x % 2 == 0 -> black
                else -> white
            }
        }
        assertEquals(40, detect(rows))
    }

    @Test
    fun `a short label on a wide image is detected`() {
        // A one-letter name covers only a few percent of a wide row. The blank
        // threshold must stay low enough that its lines are not read as empty
        // band, or every short label on a large photo is missed.
        val rows = image(4000, 1000) { x, y ->
            when {
                y < 800 -> photo
                y in 880..919 && x in 1950..2049 -> black
                else -> white
            }
        }
        assertEquals(200, detect(rows))
    }

    @Test
    fun `a text block flush with the edge is a footer`() {
        // An earlier crop can consume the outer padding and leave the text on
        // the edge. The block still reads as text: many glyph runs, centred, and
        // a blank line between it and the picture.
        val rows = image(400, 500) { x, y ->
            when {
                y < 476 -> photo
                y in 489..499 && x in 10..389 && x % 3 == 0 -> black
                else -> white
            }
        }
        assertEquals(24, detect(rows))
    }

    @Test
    fun `a solid block flush with the edge is not a footer`() {
        // Same geometry as the old "label flush with the edge" case: a centred
        // solid bar. It has one ink run per line, not glyph gaps, so it stays
        // picture content.
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y >= 493 && x in 150..249 -> black
                else -> white
            }
        }
        assertNull(detect(rows))
    }

    @Test
    fun `a centred solid picture bar is not a footer`() {
        // A 40% wide solid run has the width and position of a label, but not
        // the glyph gaps: it is one contiguous block, so it is picture content.
        val rows = image(400, 500) { x, y ->
            when {
                y < 440 -> photo
                y in 450..459 && x in 120..279 -> black
                else -> white
            }
        }
        assertNull(detect(rows))
    }

    @Test
    fun `a multi-line label is one band`() {
        // Two lines separated by a blank gap are one label: the gap must not end
        // the band, or only the line nearer the edge would be cropped.
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y in 470..475 && x in 20..379 && x % 2 == 0 -> black
                y in 480..485 && x in 20..379 && x % 2 == 0 -> black
                else -> white
            }
        }
        assertEquals(40, detect(rows))
    }

    @Test
    fun `a solid bar through the label is not a footer`() {
        // A row that is almost all ink inside a label run cannot be told from a
        // thick glyph, so the detector answers "no band" instead of cropping the
        // rows below the bar and leaving the rest.
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y == 478 -> black
                y in 479..488 && x in 20..379 && x % 2 == 0 -> black
                else -> white
            }
        }
        assertNull(detect(rows))
    }

    @Test
    fun `a tall low-contrast picture edge ends the band and is not cropped`() {
        // The picture rows carry only 25% ink, below the content threshold, so
        // the run height is what tells them from a label line.
        val rows = image(400, 500) { x, y ->
            when {
                y >= 460 -> when {
                    y in 484..489 && x in 20..379 && x % 2 == 0 -> black
                    else -> white
                }
                x in 150..249 -> black
                else -> white
            }
        }
        assertEquals(40, detect(rows))
    }

    @Test
    fun `a label line taller than the setting is picture content`() {
        // A 30-row line is a band at the default 10% ceiling but too tall to be
        // a line of type at 5%, where it is treated as the picture and skipped.
        val rows = image(400, 500) { x, y ->
            when {
                y < 440 -> photo
                y in 455..484 && x in 20..379 && x % 2 == 0 -> black
                else -> white
            }
        }
        assertEquals(60, detect(rows))
        assertNull(detect(rows, maxLabelLinePercent = 5))
    }

    @Test
    fun `the tolerance absorbs a re-saved band`() {
        // The edge rows keep the pure colour, the rest of the band is 10 levels
        // off: a compression/upload round trip. At 0% tolerance the band is not
        // recognised; at the default 8% it is.
        val rows = image(400, 500) { x, y ->
            when {
                y < 460 -> photo
                y >= 497 -> white
                x in 150 until 250 && y in 476..481 -> black
                else -> 0xFFF5F5F5.toInt()
            }
        }
        assertNull(detect(rows, tolerance = 0))
        assertEquals(40, detect(rows, tolerance = 8))
    }

    @Test
    fun `an eight percent band is the inverse of the band tool`() {
        // The band adds round(body * 8 / 100) pixels; removing it from the
        // resulting dimension must take the same pixels back, for either axis.
        assertEquals(80, FooterBandDetector.fixedBand(1080, 8))
    }

    @Test
    fun `the manual percentage is clamped to the offered range`() {
        assertEquals(1, FooterBandDetector.fixedBand(100, 0))
        // 200% is clamped to the 40% ceiling: 100 * 40 / 140.
        assertEquals(28, FooterBandDetector.fixedBand(100, 200))
    }
}
