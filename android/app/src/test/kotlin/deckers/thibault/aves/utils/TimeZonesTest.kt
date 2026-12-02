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

package deckers.thibault.aves.utils

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

/** EXIF/XMP time zone offsets must round-trip, including the negative ones from #637. */
class TimeZonesTest {
    @Test
    fun formatsOffsetsWithSignAndPadding() {
        assertEquals("+00:00", TimeZones.format(0))
        assertEquals("+05:30", TimeZones.format(330))
        assertEquals("-06:00", TimeZones.format(-360))
        assertEquals("+12:00", TimeZones.format(720))
        assertEquals("-09:30", TimeZones.format(-570))
    }

    @Test
    fun parsesSignedOffsets() {
        assertEquals(330, TimeZones.parse("+05:30"))
        assertEquals(-360, TimeZones.parse("-06:00"))
        assertEquals(840, TimeZones.parse("+14:00"))
        assertEquals(0, TimeZones.parse("+00:00"))
    }

    @Test
    fun rejectsMalformedOffsets() {
        assertNull(TimeZones.parse(null))
        assertNull(TimeZones.parse(""))
        assertNull(TimeZones.parse("garbage"))
        assertNull(TimeZones.parse("05:30"))
    }

    @Test
    fun parsesOffsetSuffixedToADateTime() {
        assertEquals(330, TimeZones.parse("1990-02-11T10:00:00+05:30"))
    }

    @Test
    fun roundTripsEveryQuarterHour() {
        for (offsetMinutes in -720..720 step 15) {
            assertEquals(offsetMinutes, TimeZones.parse(TimeZones.format(offsetMinutes)))
        }
    }
}
