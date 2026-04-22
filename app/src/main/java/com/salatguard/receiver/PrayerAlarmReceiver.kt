package com.salatguard.receiver

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.salatguard.domain.model.PrayerName
import com.salatguard.service.AppLockForegroundService

/**
 * BroadcastReceiver that fires when AlarmManager triggers a prayer time.
 * Starts the AppLockForegroundService immediately with the prayer name.
 *
 * Using AlarmManager.setExactAndAllowWhileIdle() ensures this fires
 * even in Doze mode, unlike WorkManager which can be deferred.
 */
class PrayerAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val TAG = "PrayerAlarmReceiver"
        const val EXTRA_PRAYER_NAME = "extra_prayer_name"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val prayerNameStr = intent.getStringExtra(EXTRA_PRAYER_NAME)
        val prayerName = prayerNameStr?.let { PrayerName.fromString(it) }

        if (prayerName == null) {
            Log.e(TAG, "Received alarm without valid prayer name: $prayerNameStr")
            return
        }

        Log.i(TAG, "⏰ Alarm fired for ${prayerName.displayName} — starting lock service")

        val serviceIntent = Intent(context, AppLockForegroundService::class.java).apply {
            putExtra(AppLockForegroundService.EXTRA_PRAYER_NAME, prayerName.name)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
