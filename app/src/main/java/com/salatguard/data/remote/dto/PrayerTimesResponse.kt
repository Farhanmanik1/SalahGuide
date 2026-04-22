package com.salatguard.data.remote.dto

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

/**
 * Root response from GET /v1/timings/{timestamp}
 *
 * Example:
 * {
 *   "code": 200,
 *   "status": "OK",
 *   "data": { ... }
 * }
 */
@JsonClass(generateAdapter = true)
data class PrayerTimesResponse(
    @Json(name = "code") val code: Int,
    @Json(name = "status") val status: String,
    @Json(name = "data") val data: TimingsData
)

// ─────────────────────────────────────────────────────────────────────────────

@JsonClass(generateAdapter = true)
data class TimingsData(
    @Json(name = "timings") val timings: Timings,
    @Json(name = "date") val date: DateInfo,
    @Json(name = "meta") val meta: Meta
)

// ─────────────────────────────────────────────────────────────────────────────

/**
 * Prayer time strings from the API.
 * Returned as "HH:mm" or "HH:mm (TZ)" — use [com.salatguard.util.TimeUtils.parseAladhanTime]
 * to parse these safely.
 */
@JsonClass(generateAdapter = true)
data class Timings(
    @Json(name = "Fajr") val fajr: String,
    @Json(name = "Sunrise") val sunrise: String,
    @Json(name = "Dhuhr") val dhuhr: String,
    @Json(name = "Asr") val asr: String,
    @Json(name = "Sunset") val sunset: String,
    @Json(name = "Maghrib") val maghrib: String,
    @Json(name = "Isha") val isha: String,
    @Json(name = "Imsak") val imsak: String,
    @Json(name = "Midnight") val midnight: String
)

// ─────────────────────────────────────────────────────────────────────────────

@JsonClass(generateAdapter = true)
data class DateInfo(
    @Json(name = "readable") val readable: String,
    @Json(name = "timestamp") val timestamp: String,
    @Json(name = "gregorian") val gregorian: GregorianDate,
    @Json(name = "hijri") val hijri: HijriDate
)

@JsonClass(generateAdapter = true)
data class GregorianDate(
    @Json(name = "date") val date: String,       // "DD-MM-YYYY"
    @Json(name = "day") val day: String,
    @Json(name = "month") val month: GregorianMonth,
    @Json(name = "year") val year: String
)

@JsonClass(generateAdapter = true)
data class GregorianMonth(
    @Json(name = "number") val number: Int,
    @Json(name = "en") val en: String
)

@JsonClass(generateAdapter = true)
data class HijriDate(
    @Json(name = "date") val date: String,       // "DD-MM-YYYY (Hijri)"
    @Json(name = "day") val day: String,
    @Json(name = "month") val month: HijriMonth,
    @Json(name = "year") val year: String
)

@JsonClass(generateAdapter = true)
data class HijriMonth(
    @Json(name = "number") val number: Int,
    @Json(name = "en") val en: String,
    @Json(name = "ar") val ar: String
)

// ─────────────────────────────────────────────────────────────────────────────

@JsonClass(generateAdapter = true)
data class Meta(
    @Json(name = "latitude") val latitude: Double,
    @Json(name = "longitude") val longitude: Double,
    @Json(name = "timezone") val timezone: String,
    @Json(name = "method") val method: MethodInfo,
    // API returns a string e.g. "Standard" or "Hanafi", not an int
    @Json(name = "school") val school: String,
    // offset values can be fractional in some regions
    @Json(name = "offset") val offset: Map<String, Double>
)

@JsonClass(generateAdapter = true)
data class MethodInfo(
    @Json(name = "id") val id: Int,
    @Json(name = "name") val name: String
)
