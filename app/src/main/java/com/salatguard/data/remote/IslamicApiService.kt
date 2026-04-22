package com.salatguard.data.remote

import com.salatguard.data.remote.dto.IslamicApiResponse
import retrofit2.http.GET
import retrofit2.http.Query

/**
 * Retrofit interface for the IslamicAPI Prayer Time endpoint.
 *
 * Base URL : https://islamicapi.com/
 * Docs     : https://islamicapi.com/doc/prayer-time/
 *
 * GET /api/v1/prayer-time/?lat={lat}&lon={lon}&api_key={key}
 *
 * The API key is injected via OkHttp interceptor in AppModule so we don't
 * repeat it on every call site.
 */
interface IslamicApiService {

    @GET("api/v1/prayer-time/")
    suspend fun getPrayerTimes(
        @Query("lat")    latitude:  Double,
        @Query("lon")    longitude: Double,
        @Query("method") method:    Int    = 1,   // 1 = Karachi (used across South Asia / Middle East)
        @Query("school") school:    Int    = 1    // 1 = Shafi (default), 2 = Hanafi
    ): IslamicApiResponse
}
