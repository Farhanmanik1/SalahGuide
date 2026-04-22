package com.salatguard.util

import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.util.Locale

/**
 * Utilities for parsing and formatting prayer times returned by the Aladhan API.
 *
 * The Aladhan API returns times in two possible formats:
 *   - "05:30"          (clean time)
 *   - "05:30 (PKT)"   (time with timezone abbreviation suffix)
 *
 * Both formats must be handled gracefully.
 */
object TimeUtils {

    private val TIME_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("HH:mm")
    private val DISPLAY_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("h:mm a", Locale.ENGLISH)

    /**
     * Parses an Aladhan API time string into a [LocalTime].
     *
     * Strips any timezone suffix (e.g. " (PKT)", " (+05:00)") before parsing.
     *
     * @throws java.time.format.DateTimeParseException if format is completely unexpected.
     */
    fun parseAladhanTime(timeStr: String): LocalTime {
        // Take only the part before any whitespace (e.g. "05:30" from "05:30 (PKT)")
        val clean = timeStr.trim().substringBefore(" ")
        return LocalTime.parse(clean, TIME_FORMATTER)
    }

    /**
     * Formats a [LocalTime] to "HH:mm" string (24-hour internal use).
     */
    fun format(time: LocalTime): String = time.format(TIME_FORMATTER)

    /**
     * Formats a [LocalTime] to 12-hour display string, e.g. "5:30 AM" or "7:45 PM".
     */
    fun formatTo12Hour(time: LocalTime): String = time.format(DISPLAY_FORMATTER)

    /**
     * Formats seconds into a "MM:SS" countdown display string.
     */
    fun formatCountdown(totalSeconds: Long): String {
        val minutes = totalSeconds / 60
        val seconds = totalSeconds % 60
        return "%02d:%02d".format(minutes, seconds)
    }
}
