package deckers.thibault.aves.model.provider

import deckers.thibault.aves.utils.TimeZones
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import java.time.LocalDate
import java.time.Month
import java.util.TimeZone

class ImageProviderTest {
    @Test
    fun imageProvider_CorrectEmailSimple_ReturnsTrue() {
        fun millisAt(month: Month, day: Int) =
            LocalDate.of(1990, month, day).atStartOfDay(TimeZones.UTC.toZoneId()).toInstant().toEpochMilli()

        val winter = millisAt(Month.FEBRUARY, 11)
        val summer = millisAt(Month.JULY, 11)

        assertEquals("+01:00", TimeZones.format(TimeZone.getTimeZone("Europe/Paris"), winter))
        assertEquals("+00:00", TimeZones.format(TimeZone.getTimeZone("UTC"), winter))
        assertEquals("+05:30", TimeZones.format(TimeZone.getTimeZone("Asia/Kolkata"), winter))
        assertEquals("-06:00", TimeZones.format(TimeZone.getTimeZone("America/Chicago"), winter))

        // The date must participate, so a summer date has to follow DST.
        assertEquals("+02:00", TimeZones.format(TimeZone.getTimeZone("Europe/Paris"), summer))
        assertEquals("-05:00", TimeZones.format(TimeZone.getTimeZone("America/Chicago"), summer))
    }
}
