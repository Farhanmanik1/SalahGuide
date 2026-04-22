package com.salatguard.data.remote.dto

import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

/**
 * Root response from IslamicAPI prayer-time endpoint.
 *
 * Shape:
 * {
 *   "code": 200,
 *   "status": "success",
 *   "data": {
 *     "times": { "Fajr": "03:48", "Sunrise": "05:17", ... },
 *     "date": { "readable": "28 May 2025", "timestamp": "...", "hijri": {...}, "gregorian": {...} },
 *     "qibla": { "direction": {...}, "distance": {...} },
 *     "timezone": { "name": "Asia/Kolkata", ... }
 *   }
 * }
 */
@JsonClass(generateAdapter = true)
data class IslamicApiResponse(
    @Json(name = "code")   val code:   Int,
    @Json(name = "status") val status: String,
    @Json(name = "data")   val data:   IslamicApiData
)

@JsonClass(generateAdapter = true)
data class IslamicApiData(
    @Json(name = "times")    val times:    IslamicApiTimes,
    @Json(name = "date")     val date:     IslamicApiDate,
    @Json(name = "timezone") val timezone: IslamicApiTimezone
)

/**
 * Prayer times — returned as "HH:mm" strings (24-hour).
 */
@JsonClass(generateAdapter = true)
data class IslamicApiTimes(
    @Json(name = "Fajr")    val fajr:    String,
    @Json(name = "Sunrise") val sunrise: String,
    @Json(name = "Dhuhr")   val dhuhr:   String,
    @Json(name = "Asr")     val asr:     String,
    @Json(name = "Maghrib") val maghrib: String,
    @Json(name = "Isha")    val isha:    String,
    @Json(name = "Imsak")   val imsak:   String    = "",
    @Json(name = "Midnight") val midnight: String  = ""
)

@JsonClass(generateAdapter = true)
data class IslamicApiDate(
    @Json(name = "readable")  val readable:  String,
    @Json(name = "timestamp") val timestamp: String,
    @Json(name = "hijri")     val hijri:     IslamicHijriDate,
    @Json(name = "gregorian") val gregorian: IslamicGregorianDate
)

@JsonClass(generateAdapter = true)
data class IslamicHijriDate(
    @Json(name = "date")    val date:  String,
    @Json(name = "day")     val day:   String,
    @Json(name = "month")   val month: IslamicHijriMonth,
    @Json(name = "year")    val year:  String
)

@JsonClass(generateAdapter = true)
data class IslamicHijriMonth(
    @Json(name = "number") val number: Int,
    @Json(name = "en")     val en:     String,
    @Json(name = "ar")     val ar:     String
)

@JsonClass(generateAdapter = true)
data class IslamicGregorianDate(
    @Json(name = "date")  val date:  String,
    @Json(name = "day")   val day:   String,
    @Json(name = "month") val month: IslamicGregorianMonth,
    @Json(name = "year")  val year:  String
)

@JsonClass(generateAdapter = true)
data class IslamicGregorianMonth(
    @Json(name = "number") val number: Int,
    @Json(name = "en")     val en:     String
)

@JsonClass(generateAdapter = true)
data class IslamicApiTimezone(
    @Json(name = "name")       val name:      String,
    @Json(name = "utc_offset") val utcOffset: String = ""
)
