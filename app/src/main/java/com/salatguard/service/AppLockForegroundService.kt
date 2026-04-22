package com.salatguard.service

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import com.salatguard.R
import com.salatguard.config.RestrictedAppsConfig
import com.salatguard.domain.model.PrayerName
import com.salatguard.ui.MainActivity
import com.salatguard.ui.SystemAlertWindowManager
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.launchIn
import kotlinx.coroutines.flow.onEach

/**
 * The core engine of SalatGuard.
 *
 * Runs as a Foreground Service (type="specialUse") starting precisely at Azan time.
 *
 * Lifecycle:
 *  1. Started by [PrayerTriggerWorker] at Azan.
 *  2. Posts a persistent notification (required by Android).
 *  3. Launches a coroutine to poll the foreground package every 500ms via [ForegroundPackagePoller].
 *  4. If a restricted app is detected, displays the full-screen [SystemAlertWindowManager] overlay.
 *  5. In Step 4, the ViewModel will call stopSelf() when the prayer timer reaches 0.
 */
class AppLockForegroundService : Service() {

    companion object {
        const val TAG = "AppLockForegroundService"
        const val EXTRA_PRAYER_NAME = "extra_prayer_name"
        private const val NOTIFICATION_ID = 786
        private const val CHANNEL_ID = "salatguard_active_lock_channel"
    }

    private val serviceScope = CoroutineScope(Dispatchers.Main + Job())
    private lateinit var packagePoller: ForegroundPackagePoller
    private lateinit var overlayManager: SystemAlertWindowManager

    private var activePrayer: PrayerName? = null
    private var isOverlayShowing = false

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service onCreate")
        packagePoller = ForegroundPackagePoller(this)
        overlayManager = SystemAlertWindowManager(this)
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prayerNameStr = intent?.getStringExtra(EXTRA_PRAYER_NAME)
        if (prayerNameStr == null) {
            Log.e(TAG, "Started without prayer name, stopping.")
            stopSelf()
            return START_NOT_STICKY
        }

        activePrayer = PrayerName.fromString(prayerNameStr)
        Log.d(TAG, "Service started for prayer: ${activePrayer?.displayName}")

        // 1. Become a Foreground Service immediately (must happen within 5s of start)
        startForeground(NOTIFICATION_ID, buildNotification(activePrayer!!))

        // 2. Start polling for restricted apps
        startMonitoring()

        // If the service is killed by the OS, restart it (we want to maintain the lock)
        return START_STICKY
    }

    private fun startMonitoring() {
        packagePoller.startPolling(pollIntervalMs = 500L)
            .onEach { foregroundApp ->
                Log.d(TAG, "Foreground app changed to: $foregroundApp")
                
                if (RestrictedAppsConfig.isRestricted(foregroundApp)) {
                    Log.i(TAG, "Restricted app detected ($foregroundApp). Showing overlay.")
                    if (!isOverlayShowing) {
                        activePrayer?.let { overlayManager.showOverlay(it) }
                        isOverlayShowing = true
                    }
                } else if (RestrictedAppsConfig.isWhitelisted(foregroundApp)) {
                    // Only hide the overlay if they explicitly opened a whitelisted app
                    // (like the phone dialer or the launcher). If they try to go back to the 
                    // restricted app, the next 500ms poll will catch it and re-show the overlay.
                    if (isOverlayShowing) {
                        Log.i(TAG, "Whitelisted app detected ($foregroundApp). Hiding overlay temporarily.")
                        overlayManager.hideOverlay()
                        isOverlayShowing = false
                    }
                }
            }
            .launchIn(serviceScope) // Runs until the service is destroyed
    }

    override fun onDestroy() {
        Log.d(TAG, "Service onDestroy — Lock period finished")
        serviceScope.cancel()
        overlayManager.destroy() // Clears ViewModelStore to prevent memory leaks
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // ─── Notification Boilerplate ───────────────────────────────────────────

    private fun buildNotification(prayer: PrayerName): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(getString(R.string.notification_title) + " - ${prayer.displayName}")
            .setContentText(getString(R.string.notification_text))
            // TODO: Ensure an actual drawable exists at res/drawable/ic_lock.xml later
            .setSmallIcon(android.R.drawable.ic_secure) 
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.notification_channel_name),
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = getString(R.string.notification_channel_desc)
                setSound(null, null) // Silent background monitoring
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }
}
