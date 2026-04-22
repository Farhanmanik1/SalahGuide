package com.salatguard.domain.model

import java.time.LocalTime

/**
 * Represents a single prayer with its scheduled time for a given day.
 *
 * @param name   The prayer identity and lock-duration metadata.
 * @param time   The local wall-clock time the prayer begins (Azan time).
 */
data class Prayer(
    val name: PrayerName,
    val time: LocalTime
)
