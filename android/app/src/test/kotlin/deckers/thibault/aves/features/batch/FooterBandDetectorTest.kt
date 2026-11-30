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
 * The decisions a footer removal makes without the user: what counts as the
 * band, when a plain edge is not one, and how the manual percentage inverts the
 * footer tool. A wrong answer crops real pixels, so every case is a plain row
 * buffer here rather than a device-only check.
 */
class FooterBandDetectorTest {
    private val white = 0xFFFFFFFF.toInt()
    private val black = 0xFF000000.toInt()
    private val photo = 0xFF3366AA.toInt()

    private class Rows(val width: Int, val height: Int, val pixels: IntArray) {
        fun read(y: Int, out: IntArray) = pixels.copyInto(out, 0, y * width, (y + 1) * width)
    }

    private fun image(width: Int, height: Int, pixel: (x: Int, y: Int) -> Int) = Rows(
        width = width,
        height = height,
        pixels = IntArray(width * height) { index -> pixel(index % width, index / width) },
    )

    private fun detect(rows: Rows, atTop: Boolean = false, tolerance: Int = 8, maxLabelLinePercent: Int = FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT): Int? = FooterBandDetector.detect(
        width = rows.width,
        height = rows.height,
        readRow = rows::read,
        atTop = atTop,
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

    @Test
    fun `a bottom band with a centred label is detected`() {
        assertEquals(40, detect(labelledBand(400, 500, atTop = false)))
    }

    @Test
    fun `a top band with a centred label is detected`() {
        assertEquals(40, detect(labelledBand(400, 500, atTop = true), atTop = true))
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
    fun `a label flush with the edge is not a footer`() {
        // The tool draws the label inside a blank margin; a centred block
        // touching the edge is picture content.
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
    fun `an eight percent band is the inverse of the footer tool`() {
        // The footer adds round(body * 8 / 100) rows; removing it from the
        // resulting height must take the same pixels back.
        assertEquals(80, FooterBandDetector.fixedBand(1080, 8))
    }

    @Test
    fun `the manual percentage is clamped to the offered range`() {
        assertEquals(1, FooterBandDetector.fixedBand(100, 0))
        // 200% is clamped to the 40% ceiling: 100 * 40 / 140.
        assertEquals(28, FooterBandDetector.fixedBand(100, 200))
    }
}
