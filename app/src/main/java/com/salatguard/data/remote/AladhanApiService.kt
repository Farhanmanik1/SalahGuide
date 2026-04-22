package com.salatguard.data.remote

import com.salatguard.data.remote.dto.PrayerTimesResponse
import retrofit2.http.GET
import retrofit2.http.Path
import retrofit2.http.Query

/**
 * Retrofit interface for the Aladhan Prayer Times API.
 *
 * Base URL: https://api.aladhan.com/
 * Docs: https://aladhan.com/prayer-times-api
 *
 * We use the coordinate-based endpoint: GET /v1/timings/{timestamp}
 * This avoids relying on city-name string matching which can be unreliable.
 *
 * @param timestamp  Unix epoch seconds for the desired date (today = System.currentTimeMillis() / 1000)
 * @param latitude   Device latitude from FusedLocationClient
 * @param longitude  Device longitude from FusedLocationClient
 * @param method     Calculation method ID. Default: 1 (University of Islamic Sciences, Karachi)
 * @param school     Juristic school for Asr: 0 = Shafi (default), 1 = Hanafi
 * @param tune       Optional fine-tuning offset in minutes for each prayer (comma-separated)
 */
interface AladhanApiService {

    @GET("v1/timings/{timestamp}")
    suspend fun getTimingsByCoordinates(
        @Path("timestamp") timestamp: Long,
        @Query("latitude") latitude: Double,
        @Query("longitude") longitude: Double,
        @Query("method") method: Int = 1,
        @Query("school") school: Int = 0,
        @Query("tune") tune: String? = null
    ): PrayerTimesResponse

    /**
     * Fetch prayer times by city/country name.
     * Aladhan resolves the city to coordinates internally.
     * E.g. city="Panaji" country="India" method=1
     */
    @GET("v1/timingsByCity/{timestamp}")
    suspend fun getTimingsByCity(
        @Path("timestamp") timestamp: Long,
        @Query("city") city: String,
        @Query("country") country: String,
        @Query("method") method: Int = 1,
        @Query("school") school: Int = 0
    ): PrayerTimesResponse
}
