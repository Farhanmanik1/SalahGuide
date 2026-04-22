package com.salatguard.work

import android.content.Context
import android.util.Log
import androidx.hilt.work.HiltWorker
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.salatguard.data.repository.PrayerTimesRepository
import dagger.assisted.Assisted
import dagger.assisted.AssistedInject
import java.time.LocalDate
import java.time.format.DateTimeFormatter

/**
 * WorkManager Worker that runs daily at midnight to:
 *  1. Fetch today's prayer times from the Aladhan API (or Room cache).
 *  2. Schedule 5 [PrayerTriggerWorker] jobs — one for each prayer.
 *  3. Prune old Room DB entries (handled inside [PrayerTimesRepository]).
 *
 * This Worker is injected via Hilt using the @HiltWorker pattern.
 * It runs as a PeriodicWork (24h interval) and also as an immediate
 * OneTimeWork on first launch / boot.
 *
 * Retry policy: up to 3 attempts with exponential backoff (WorkManager default).
 */
@HiltWorker
class DailySchedulerWorker @AssistedInject constructor(
    @Assisted private val context: Context,
    @Assisted workerParams: WorkerParameters,
    private val prayerTimesRepository: PrayerTimesRepository,
    private val workScheduler: WorkScheduler
) : CoroutineWorker(context, workerParams) {

    companion object {
        const val TAG = "DailySchedulerWorker"
        val DATE_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("dd-MM-yyyy")
    }

    override suspend fun doWork(): Result {
        Log.d(TAG, "doWork() started for ${LocalDate.now().format(DATE_FORMATTER)}")

        return try {
            // Fetch schedule (cache-first, falls back to API)
            // Note: Location permission checked at app startup during onboarding.
            // Workers run after permission is granted, so this suppress is safe.
            @Suppress("MissingPermission")
            val scheduleResult = prayerTimesRepository.getTodaySchedule()

            if (scheduleResult.isFailure) {
                Log.w(TAG, "Failed to get schedule: ${scheduleResult.exceptionOrNull()?.message}")
                // Retry if we have attempts left, otherwise fail silently
                return if (runAttemptCount < 2) Result.retry() else Result.failure()
            }

            val schedule = scheduleResult.getOrThrow()
            Log.d(TAG, "Got schedule: ${schedule.prayers.size} prayers")

            // Schedule the 5 prayer trigger workers
            workScheduler.schedulePrayerTriggers(schedule)

            Log.d(TAG, "doWork() complete — all prayer triggers scheduled")
            Result.success()

        } catch (e: Exception) {
            Log.e(TAG, "doWork() threw: ${e.message}")
            if (runAttemptCount < 2) Result.retry() else Result.failure()
        }
    }
}
