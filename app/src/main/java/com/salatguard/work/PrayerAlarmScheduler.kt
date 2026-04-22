package com.salatguard.work

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.salatguard.domain.model.PrayerName
import com.salatguard.domain.model.PrayerSchedule
import com.salatguard.receiver.PrayerAlarmReceiver
import dagger.hilt.android.qualifiers.ApplicationContext
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.util.concurrent.TimeUnit
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Schedules exact alarm triggers for each prayer using AlarmManager.
 *
 * Replaces WorkManager for the prayer time firing because WorkManager
 * uses inexact scheduling and can defer by 10-60 minutes — totally unacceptable
 * for a prayer time app! AlarmManager.setExactAndAllowWhileIdle() fires
 * precisely at the Azan time even in Doze mode.
 *
 * WorkManager is still used for the daily *fetch* of prayer times from the API.
 */
@Singleton
class PrayerAlarmScheduler @Inject constructor(
    @ApplicationContext private val context: Context
) {
    companion object {
        const val TAG = "PrayerAlarmScheduler"
        // Request codes per prayer (must be unique for PendingIntent)
        private val REQUEST_CODES = mapOf(
            PrayerName.FAJR    to 1001,
            PrayerName.DHUHR   to 1002,
            PrayerName.ASR     to 1003,
            PrayerName.MAGHRIB to 1004,
            PrayerName.ISHA    to 1005
        )
    }

    private val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    /**
     * Schedules exact alarms for all future prayers in [schedule].
     * Past prayers are skipped. Existing alarms for the same prayer are replaced.
     */
    fun schedulePrayerAlarms(schedule: PrayerSchedule) {
        val nowMs = System.currentTimeMillis()

        schedule.prayers.forEach { prayer ->
            val prayerTimeMs = prayer.time
                .atDate(LocalDate.now())
                .atZone(ZoneId.systemDefault())
                .toInstant()
                .toEpochMilli()

            if (prayerTimeMs > nowMs) {
                val pendingIntent = buildPendingIntent(prayer.name)

                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            prayerTimeMs,
                            pendingIntent
                        )
                    } else {
                        alarmManager.setExact(
                            AlarmManager.RTC_WAKEUP,
                            prayerTimeMs,
                            pendingIntent
                        )
                    }
                    val minsAway = (prayerTimeMs - nowMs) / 1000 / 60
                    Log.i(TAG, "✅ Alarm set for ${prayer.name.displayName} in ${minsAway}m")
                } catch (e: SecurityException) {
                    Log.e(TAG, "Cannot set exact alarm (missing permission?): ${e.message}")
                }
            } else {
                Log.d(TAG, "⏭ Skipping ${prayer.name.displayName} — already passed")
            }
        }
    }

    /** Cancels all pending prayer alarms */
    fun cancelAllAlarms() {
        PrayerName.entries.forEach { prayer ->
            alarmManager.cancel(buildPendingIntent(prayer))
            Log.d(TAG, "Cancelled alarm for ${prayer.displayName}")
        }
    }

    private fun buildPendingIntent(prayer: PrayerName): PendingIntent {
        val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
            putExtra(PrayerAlarmReceiver.EXTRA_PRAYER_NAME, prayer.name)
        }
        val requestCode = REQUEST_CODES[prayer] ?: prayer.ordinal + 1000
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
