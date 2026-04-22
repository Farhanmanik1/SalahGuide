package com.salatguard.work

import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.hilt.work.HiltWorker
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.salatguard.domain.model.PrayerName
import com.salatguard.service.AppLockForegroundService
import dagger.assisted.Assisted
import dagger.assisted.AssistedInject

/**
 * WorkManager Worker that fires at exact Azan time for a specific prayer.
 *
 * What it does:
 *  1. Reads the prayer name from input [WorkerParameters.inputData].
 *  2. Starts [AppLockForegroundService] with the prayer name as an extra.
 *  3. The Service handles all lock-screen, overlay, and monitoring logic.
 *
 * This Worker is intentionally minimal — it exists solely as the bridge
 * between WorkManager's time-based scheduling and the Foreground Service
 * that does the actual heavy lifting.
 *
 * Play Store compliance note:
 * Using WorkManager (not AlarmManager) intentionally — AlarmManager exact alarms
 * require SCHEDULE_EXACT_ALARM permission (Play Store restricted) and are unreliable
 * in Doze mode. WorkManager uses JobScheduler internally which is Doze-safe.
 */
@HiltWorker
class PrayerTriggerWorker @AssistedInject constructor(
    @Assisted private val context: Context,
    @Assisted workerParams: WorkerParameters
) : CoroutineWorker(context, workerParams) {

    companion object {
        const val TAG = "PrayerTriggerWorker"
        const val INPUT_PRAYER_NAME = "prayer_name"
    }

    override suspend fun doWork(): Result {
        val prayerNameStr = inputData.getString(INPUT_PRAYER_NAME)
            ?: return Result.failure().also {
                Log.e(TAG, "No prayer name in input data — cannot start lock service")
            }

        val prayerName = PrayerName.fromString(prayerNameStr)
            ?: return Result.failure().also {
                Log.e(TAG, "Unknown prayer name: $prayerNameStr")
            }

        Log.d(TAG, "Azan time! Starting lock service for ${prayerName.displayName}")

        val serviceIntent = Intent(context, AppLockForegroundService::class.java).apply {
            putExtra(AppLockForegroundService.EXTRA_PRAYER_NAME, prayerName.name)
        }

        // startForegroundService required for API 26+ (our minSdk)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        return Result.success()
    }
}
