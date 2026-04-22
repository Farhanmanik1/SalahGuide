package com.salatguard.domain.model

import java.time.LocalDate
import java.time.LocalTime

/**
 * The full prayer schedule for a given calendar day.
 *
 * Contains the ordered list of the 5 obligatory prayers and geographic
 * metadata captured at fetch time (for caching & debugging).
 *
 * @param date       The local calendar date this schedule applies to.
 * @param prayers    Ordered list of the 5 prayers (Fajr→Isha).
 * @param timezone   IANA timezone identifier returned by the Aladhan API (e.g. "Asia/Karachi").
 * @param latitude   Device latitude used to fetch this schedule.
 * @param longitude  Device longitude used to fetch this schedule.
 */
data class PrayerSchedule(
    val date: LocalDate,
    val prayers: List<Prayer>,
    val timezone: String,
    val latitude: Double,
    val longitude: Double
) {
    /**
     * Returns the prayer that is currently active (most recent prayer whose
     * time has already passed). Returns null before Fajr.
     */
    fun currentPrayer(now: LocalTime = LocalTime.now()): Prayer? =
        prayers.lastOrNull { it.time <= now }

    /**
     * Returns the next upcoming prayer. Returns null after Isha.
     */
    fun nextPrayer(now: LocalTime = LocalTime.now()): Prayer? =
        prayers.firstOrNull { it.time > now }

    /**
     * Returns minutes until the next prayer, or null if no upcoming prayers today.
     */
    fun minutesUntilNextPrayer(now: LocalTime = LocalTime.now()): Long? {
        val next = nextPrayer(now) ?: return null
        return java.time.temporal.ChronoUnit.MINUTES.between(now, next.time)
    }
}
