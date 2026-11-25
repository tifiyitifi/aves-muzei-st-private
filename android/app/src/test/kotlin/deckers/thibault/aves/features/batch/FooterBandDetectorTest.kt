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

    private fun detect(rows: Rows, atTop: Boolean = false, tolerance: Int = 8): Int? = FooterBandDetector.detect(
        width = rows.width,
        height = rows.height,
        readRow = rows::read,
        atTop = atTop,
        tolerancePercent = tolerance,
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
