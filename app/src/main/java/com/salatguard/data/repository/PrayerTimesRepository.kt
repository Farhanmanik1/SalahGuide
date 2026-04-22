package com.salatguard.data.repository

import android.Manifest
import android.content.Context
import android.util.Log
import androidx.annotation.RequiresPermission
import com.salatguard.data.local.PrayerDao
import com.salatguard.data.local.entity.PrayerScheduleEntity
import com.salatguard.data.remote.IslamicApiService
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
 *  2. If found and location hasn't drifted → return immediately (no network).
 *  3. If missing or drifted → fetch from IslamicAPI using GPS coordinates.
 *  4. Persist API response to Room.
 *  5. Clean up entries older than 7 days to keep the DB lean.
 */
@Singleton
class PrayerTimesRepository @Inject constructor(
    @ApplicationContext private val context: Context,
    private val apiService: IslamicApiService,
    private val prayerDao: PrayerDao,
    private val locationRepository: LocationRepository,
    private val userPrefsRepository: UserPreferencesRepository
) {
    private companion object {
        const val TAG = "PrayerTimesRepository"
        val DATE_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("dd-MM-yyyy")
    }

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
                val currentLoc = try {
                    locationRepository.getCurrentLocation()
                        ?: locationRepository.getLastKnownCoordinates().let { (lat, lng) ->
                            android.location.Location("cmp").apply { latitude = lat; longitude = lng }
                        }
                } catch (e: Exception) { null }

                val locationSame = currentLoc != null &&
                    Math.abs(currentLoc.latitude  - cached.latitude)  < 0.1 &&
                    Math.abs(currentLoc.longitude - cached.longitude) < 0.1

                if (locationSame) {
                    Log.d(TAG, "Cache hit for $todayStr")
                    return Result.success(cached.toDomainModel())
                }
                Log.d(TAG, "Location drift — re-fetching")
            }
        }

        return fetchAndCache(todayStr)
    }

    @RequiresPermission(anyOf = [
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION
    ])
    private suspend fun fetchAndCache(dateStr: String): Result<PrayerSchedule> {
        return try {
            val location = locationRepository.getCurrentLocation()
                ?: run {
                    val (lat, lng) = locationRepository.getLastKnownCoordinates()
                    android.location.Location("fallback").apply {
                        latitude = lat; longitude = lng
                    }
                }

            val methodId = userPrefsRepository.calcMethodId.first()
            val schoolId = userPrefsRepository.asrSchool.first()

            Log.d(TAG, "Fetching from IslamicAPI: lat=${location.latitude}, lon=${location.longitude}, method=$methodId")

            val response = apiService.getPrayerTimes(
                latitude  = location.latitude,
                longitude = location.longitude,
                method    = methodId,
                school    = schoolId
            )

            val times = response.data.times
            val entity = PrayerScheduleEntity(
                dateStr   = dateStr,
                fajr      = times.fajr,
                dhuhr     = times.dhuhr,
                asr       = times.asr,
                maghrib   = times.maghrib,
                isha      = times.isha,
                timezone  = response.data.timezone.name,
                latitude  = location.latitude,
                longitude = location.longitude,
                calcMethod = methodId
            )
            prayerDao.insert(entity)
            pruneOldEntries()

            Log.d(TAG, "IslamicAPI: cached schedule for $dateStr — Fajr=${times.fajr}, Dhuhr=${times.dhuhr}")
            Result.success(entity.toDomainModel())

        } catch (e: Exception) {
            Log.e(TAG, "Failed to fetch prayer times: ${e.message}")
            Result.failure(e)
        }
    }

    private suspend fun pruneOldEntries() {
        val cutoff = LocalDate.now().minusDays(7).format(DATE_FORMATTER)
        prayerDao.deleteOlderThan(cutoff)
    }
}
