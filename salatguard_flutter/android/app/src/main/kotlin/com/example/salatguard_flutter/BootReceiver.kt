package com.example.salatguard_flutter

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Restarts the AppLockService after device reboot.
 * Reads saved prayer times + blocked apps from SharedPreferences
 * (persisted there by AppLockService.parseTimes()).
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return

        val prefs = context.getSharedPreferences("AppLockPrefs", Context.MODE_PRIVATE)

        // Only restart if we have saved prayer times (i.e. user had set up blocking)
        val fajr = prefs.getString("Fajr", null)
        if (fajr == null) {
            Log.d("SalatGuard", "BootReceiver: No saved prayer times — skipping restart")
            return
        }

        Log.d("SalatGuard", "BootReceiver: Restarting AppLockService after boot")

        val serviceIntent = Intent(context, AppLockService::class.java).apply {
            action = AppLockService.ACTION_START
            // Pass saved prayer times back into the service
            putExtra("fajr",    prefs.getString("Fajr", ""))
            putExtra("dhuhr",   prefs.getString("Dhuhr", ""))
            putExtra("asr",     prefs.getString("Asr", ""))
            putExtra("maghrib", prefs.getString("Maghrib", ""))
            putExtra("isha",    prefs.getString("Isha", ""))
            // Pass saved blocked apps
            val saved = prefs.getStringSet("restrictedApps", emptySet()) ?: emptySet()
            putStringArrayListExtra("blockedApps", ArrayList(saved))
            putExtra("fullPhoneLock", prefs.getBoolean("fullPhoneLock", false))
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
