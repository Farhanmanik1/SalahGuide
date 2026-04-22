package com.salatguard.domain.model

/**
 * Represents one of the 5 obligatory daily prayers.
 *
 * @param displayName     Human-readable Arabic/English name shown in UI.
 * @param durationMinutes How long the device stays locked during this prayer.
 * @param aladhanKey      Exact key name returned by the Aladhan API timings object.
 */
enum class PrayerName(
    val displayName: String,
    val durationMinutes: Int,
    val aladhanKey: String
) {
    FAJR(displayName = "Fajr",     durationMinutes = 4,  aladhanKey = "Fajr"),
    DHUHR(displayName = "Dhuhr",   durationMinutes = 12, aladhanKey = "Dhuhr"),
    ASR(displayName = "Asr",       durationMinutes = 8,  aladhanKey = "Asr"),
    MAGHRIB(displayName = "Maghrib", durationMinutes = 7, aladhanKey = "Maghrib"),
    ISHA(displayName = "Isha",     durationMinutes = 17, aladhanKey = "Isha");

    val durationSeconds: Long get() = durationMinutes * 60L

    companion object {
        fun fromString(name: String): PrayerName? =
            entries.firstOrNull { it.name.equals(name, ignoreCase = true) }
    }
}
