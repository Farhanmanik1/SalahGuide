package com.salatguard.data.local.entity

import androidx.room.Entity
import androidx.room.PrimaryKey
import com.salatguard.domain.model.Prayer
import com.salatguard.domain.model.PrayerName
import com.salatguard.domain.model.PrayerSchedule
import com.salatguard.util.TimeUtils
import java.time.LocalDate
import java.time.format.DateTimeFormatter

/**
 * Room entity that caches one day's worth of prayer times locally.
 *
 * Keyed by [dateStr] in "dd-MM-yyyy" format (matching the Aladhan API gregorian date format).
 * This allows fast O(1) lookup by date without parsing.
 *
 * Prayer times are stored as raw strings (e.g. "05:30") exactly as returned by the
 * Aladhan API, with timezone suffix stripped. Use [TimeUtils.parseAladhanTime] to parse them.
 */
@Entity(tableName = "prayer_schedules")
data class PrayerScheduleEntity(
    @PrimaryKey
    val dateStr: String,          // "dd-MM-yyyy" e.g. "16-04-2026"
    val fajr: String,             // "05:30"
    val dhuhr: String,
    val asr: String,
    val maghrib: String,
    val isha: String,
    val timezone: String,         // IANA zone id e.g. "Asia/Karachi"
    val latitude: Double,
    val longitude: Double,
    val calcMethod: Int,          // Aladhan method id used
    val fetchedAtEpochMs: Long = System.currentTimeMillis()
) {
    /**
     * Maps this Room entity to the domain [PrayerSchedule] model.
     */
    fun toDomainModel(): PrayerSchedule {
        val date = LocalDate.parse(dateStr, DateTimeFormatter.ofPattern("dd-MM-yyyy"))
        val prayers = listOf(
            Prayer(PrayerName.FAJR, TimeUtils.parseAladhanTime(fajr)),
            Prayer(PrayerName.DHUHR, TimeUtils.parseAladhanTime(dhuhr)),
            Prayer(PrayerName.ASR, TimeUtils.parseAladhanTime(asr)),
            Prayer(PrayerName.MAGHRIB, TimeUtils.parseAladhanTime(maghrib)),
            Prayer(PrayerName.ISHA, TimeUtils.parseAladhanTime(isha))
        )
        return PrayerSchedule(
            date = date,
            prayers = prayers,
            timezone = timezone,
            latitude = latitude,
            longitude = longitude
        )
    }
}
