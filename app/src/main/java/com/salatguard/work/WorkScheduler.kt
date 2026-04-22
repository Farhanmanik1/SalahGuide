package com.salatguard.work

import android.content.Context
import android.util.Log
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import com.salatguard.domain.model.PrayerName
import com.salatguard.domain.model.PrayerSchedule
import dagger.hilt.android.qualifiers.ApplicationContext
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.temporal.ChronoUnit
import java.util.Calendar
import java.util.concurrent.TimeUnit
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Centralized WorkManager scheduling helper.
 *
 * Responsible for:
 *  1. Daily sync via [enqueueUniquePeriodicWork] — fires every 24h at midnight to
 *     refresh prayer times from the Aladhan API (as required by the app spec).
 *  2. Per-prayer trigger scheduling via [OneTimeWorkRequest] with a calculated
 *     initial delay — fires each Worker at the exact Azan time.
 *
 * STRICT RULE: No AlarmManager. WorkManager is the sole scheduling mechanism.
 */
@Singleton
class WorkScheduler @Inject constructor(
    @ApplicationContext private val context: Context
) {
    companion object {
        const val TAG = "WorkScheduler"

        // Unique work names
        const val DAILY_SYNC_WORK_NAME = "salatguard_daily_sync"
        private const val PRAYER_TRIGGER_PREFIX = "salatguard_prayer_trigger_"
        const val IMMEDIATE_SYNC_WORK_NAME = "salatguard_immediate_sync"
    }

    private val workManager: WorkManager get() = WorkManager.getInstance(context)

    // ─── Daily Periodic Sync ─────────────────────────────────────────────────

    /**
     * Schedules the daily prayer-time sync to run at midnight + 5 minutes.
     *
     * Uses [ExistingPeriodicWorkPolicy.KEEP] — if already scheduled (e.g. app restart
     * or boot), the existing schedule is preserved and not reset.
     *
     * Requires CONNECTED network (WorkManager will retry automatically when
     * network becomes available, so this is safe).
     */
    fun scheduleDailySync() {
        val delayMs = millisUntilMidnightPlus5Min()

        val constraints = Constraints.Builder()
            .setRequiredNetworkType(NetworkType.CONNECTED)
            .build()

        val request = PeriodicWorkRequestBuilder<DailySchedulerWorker>(
            repeatInterval = 24L,
            repeatIntervalTimeUnit = TimeUnit.HOURS
        )
            .setInitialDelay(delayMs, TimeUnit.MILLISECONDS)
            .setConstraints(constraints)
            .build()

        workManager.enqueueUniquePeriodicWork(
            DAILY_SYNC_WORK_NAME,
            ExistingPeriodicWorkPolicy.KEEP,
            request
        )

        Log.d(TAG, "Daily sync scheduled. Initial delay: ${delayMs / 1000 / 60} min")
    }

    /**
     * Schedules an IMMEDIATE one-time sync (used on first app launch and boot).
     * Uses [ExistingWorkPolicy.KEEP] — won't re-queue if one is already pending.
     */
    fun scheduleImmediateSync() {
        val constraints = Constraints.Builder()
            .setRequiredNetworkType(NetworkType.CONNECTED)
            .build()

        val request = OneTimeWorkRequestBuilder<DailySchedulerWorker>()
            .setConstraints(constraints)
            .build()

        workManager.enqueueUniqueWork(
            IMMEDIATE_SYNC_WORK_NAME,
            ExistingWorkPolicy.KEEP,
            request
        )

        Log.d(TAG, "Immediate sync enqueued")
    }

    // ─── Per-Prayer Trigger Scheduling ───────────────────────────────────────

    /**
     * Schedules a [PrayerTriggerWorker] for each upcoming prayer in [schedule].
     * Prayers whose time has already passed today are silently skipped.
     *
     * Uses [ExistingWorkPolicy.REPLACE] so re-calling after a settings change
     * (e.g., location update, method change) correctly cancels old triggers.
     */
    fun schedulePrayerTriggers(schedule: PrayerSchedule) {
        val now = LocalDateTime.now()

        schedule.prayers.forEach { prayer ->
            val prayerDateTime = LocalDateTime.of(LocalDate.now(), prayer.time)

            if (prayerDateTime.isAfter(now)) {
                val delayMs = ChronoUnit.MILLIS.between(now, prayerDateTime)

                val inputData = workDataOf(
                    PrayerTriggerWorker.INPUT_PRAYER_NAME to prayer.name.name
                )

                val request = OneTimeWorkRequestBuilder<PrayerTriggerWorker>()
                    .setInitialDelay(delayMs, TimeUnit.MILLISECONDS)
                    .setInputData(inputData)
                    .build()

                workManager.enqueueUniqueWork(
                    "$PRAYER_TRIGGER_PREFIX${prayer.name.name}",
                    ExistingWorkPolicy.REPLACE,
                    request
                )

                Log.d(TAG, "Trigger scheduled for ${prayer.name.displayName} in ${delayMs / 1000 / 60} min")
            } else {
                Log.d(TAG, "Skipping ${prayer.name.displayName} — already passed")
            }
        }
    }

    /**
     * Cancels all pending prayer trigger workers.
     * Called when the user disables the app or during testing.
     */
    fun cancelAllPrayerTriggers() {
        PrayerName.entries.forEach { prayer ->
            workManager.cancelUniqueWork("$PRAYER_TRIGGER_PREFIX${prayer.name}")
        }
        Log.d(TAG, "All prayer triggers cancelled")
    }

    // ─── Helpers ─────────────────────────────────────────────────────────────

    /**
     * Calculates milliseconds from now until 00:05:00 tomorrow.
     * The 5-minute offset ensures the API date query lands on the new calendar day.
     */
    private fun millisUntilMidnightPlus5Min(): Long {
        val midnight = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 5)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return (midnight.timeInMillis - System.currentTimeMillis()).coerceAtLeast(0L)
    }
}
