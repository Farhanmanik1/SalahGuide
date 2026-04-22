package com.salatguard.data.repository

import android.Manifest
import android.content.Context
import android.util.Log
import androidx.annotation.RequiresPermission
import com.salatguard.data.local.PrayerDao
import com.salatguard.data.local.entity.PrayerScheduleEntity
import com.salatguard.data.remote.AladhanApiService
import com.salatguard.domain.model.PrayerSchedule
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.first
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Single source of truth for today's prayer schedule.
 *
 * Implements a cache-first strategy:
 *  1. Check Room DB for today's cached schedule.
 *  2. If found → return immediately (no network call).
 *  3. If missing → fetch from Aladhan API using current GPS coordinates.
 *  4. Persist API response to Room.
 *  5. Clean up old entries (> 7 days) to keep DB lean.
 *
 * This means after the first successful fetch, the app works completely offline
 * for the rest of the day — crucial for a reliable prayer time service.
 */
@Singleton
class PrayerTimesRepository @Inject constructor(
    @ApplicationContext private val context: Context,
    private val apiService: AladhanApiService,
    private val prayerDao: PrayerDao,
    private val locationRepository: LocationRepository,
    private val userPrefsRepository: UserPreferencesRepository
) {
    private companion object {
        const val TAG = "PrayerTimesRepository"
        val DATE_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("dd-MM-yyyy")
    }

    /**
     * Returns today's [PrayerSchedule].
     *
     * Requires location permission — call this only from contexts where
     * the user has already granted [ACCESS_FINE_LOCATION] or [ACCESS_COARSE_LOCATION].
     */
    @RequiresPermission(anyOf = [
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
    ])
    suspend fun getTodaySchedule(forceRefresh: Boolean = false): Result<PrayerSchedule> {
        val todayStr = LocalDate.now().format(DATE_FORMATTER)

        // 1. Cache hit check
        if (!forceRefresh) {
            val cached = prayerDao.getByDate(todayStr)
            if (cached != null) {
                // Check if current location significantly differs from cached location
                val currentLoc = try {
                    locationRepository.getCurrentLocation() ?: locationRepository.getLastKnownCoordinates().let { (lat, lng) ->
                        android.location.Location("cmp").apply { latitude = lat; longitude = lng }
                    }
                } catch (e: Exception) { null }

                val isLocationSame = currentLoc != null && 
                    Math.abs(currentLoc.latitude - cached.latitude) < 0.1 && 
                    Math.abs(currentLoc.longitude - cached.longitude) < 0.1

                if (isLocationSame) {
                    Log.d(TAG, "Cache hit for $todayStr (Location match)")
                    return Result.success(cached.toDomainModel())
                } else {
                    Log.d(TAG, "Location drift detected or fresh fetch needed, ignoring cache.")
                }
            }
        }

        // 2. Network fetch
        return fetchAndCache(todayStr)
    }

    @RequiresPermission(anyOf = [
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
    ])
    private suspend fun fetchAndCache(dateStr: String): Result<PrayerSchedule> {
        return try {
            // Get location
            val location = locationRepository.getCurrentLocation()
                ?: run {
                    val (lat, lng) = locationRepository.getLastKnownCoordinates()
                    android.location.Location("fallback").apply {
                        latitude = lat
                        longitude = lng
                    }
                }

            val methodId = userPrefsRepository.calcMethodId.first()
            val schoolId = userPrefsRepository.asrSchool.first()
            val timestamp = System.currentTimeMillis() / 1000

            Log.d(TAG, "Fetching from Aladhan: lat=${location.latitude}, lng=${location.longitude}, method=$methodId")

            val response = apiService.getTimingsByCoordinates(
                timestamp = timestamp,
                latitude = location.latitude,
                longitude = location.longitude,
                method = methodId,
                school = schoolId
            )

            // Map to entity and cache
            val entity = PrayerScheduleEntity(
                dateStr = dateStr,
                fajr = response.data.timings.fajr,
                dhuhr = response.data.timings.dhuhr,
                asr = response.data.timings.asr,
                maghrib = response.data.timings.maghrib,
                isha = response.data.timings.isha,
                timezone = response.data.meta.timezone,
                latitude = location.latitude,
                longitude = location.longitude,
                calcMethod = methodId
            )
            prayerDao.insert(entity)

            // Prune entries older than 7 days
            pruneOldEntries()

            Log.d(TAG, "Fetched and cached schedule for $dateStr")
            Result.success(entity.toDomainModel())

        } catch (e: Exception) {
            Log.e(TAG, "Failed to fetch prayer times: ${e.message}")
            Result.failure(e)
        }
    }

    private suspend fun pruneOldEntries() {
        // Keep last 7 days; anything older is wasted space
        val cutoff = LocalDate.now().minusDays(7).format(DATE_FORMATTER)
        prayerDao.deleteOlderThan(cutoff)
    }

    /**
     * Fetches today's schedule by city/country name.
     * Always hits the network (city searches bypass the coordinate-based cache).
     */
    suspend fun getTodayScheduleByCity(
        city: String,
        country: String
    ): Result<PrayerSchedule> {
        val todayStr = LocalDate.now().format(DATE_FORMATTER)
        return try {
            val methodId = userPrefsRepository.calcMethodId.first()
            val schoolId = userPrefsRepository.asrSchool.first()
            val timestamp = System.currentTimeMillis() / 1000

            Log.d(TAG, "Fetching by city: $city, $country (method=$methodId)")

            val response = apiService.getTimingsByCity(
                timestamp = timestamp,
                city = city,
                country = country,
                method = methodId,
                school = schoolId
            )

            val entity = PrayerScheduleEntity(
                dateStr = todayStr,
                fajr = response.data.timings.fajr,
                dhuhr = response.data.timings.dhuhr,
                asr = response.data.timings.asr,
                maghrib = response.data.timings.maghrib,
                isha = response.data.timings.isha,
                timezone = response.data.meta.timezone,
                latitude = response.data.meta.latitude,
                longitude = response.data.meta.longitude,
                calcMethod = methodId
            )

            // Overwrite any existing cached entry for today with city-accurate data
            prayerDao.insert(entity)
            pruneOldEntries()

            Log.d(TAG, "City fetch success for $city")
            Result.success(entity.toDomainModel())

        } catch (e: Exception) {
            Log.e(TAG, "City fetch failed: ${e.message}")
            Result.failure(e)
        }
    }
}
