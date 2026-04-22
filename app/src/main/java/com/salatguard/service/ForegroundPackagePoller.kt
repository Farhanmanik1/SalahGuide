package com.salatguard.service

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow

/**
 * Polls the system's [UsageStatsManager] to detect the currently active
 * foreground package.
 *
 * This is the Google Play friendly alternative to AccessibilityService.
 * Requires PACKAGE_USAGE_STATS permission to be granted by the user via
 * Settings > Apps > Special app access > Usage access.
 */
class ForegroundPackagePoller(private val context: Context) {

    private val usageStatsManager =
        context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager

    /**
     * Emits the package name of the currently active app every [pollIntervalMs].
     * Only emits when the foreground package actually changes.
     */
    fun startPolling(pollIntervalMs: Long = 500L): Flow<String> = flow {
        while (true) {
            val currentForeground = getForegroundPackage()
            if (currentForeground != null) {
                emit(currentForeground)   // Always emit; service de-dups showing the overlay
            }
            delay(pollIntervalMs)
        }
    }

    /**
     * Uses [UsageEvents] to determine the app currently in focus right now.
     * This is much more accurate than queryUsageStats() which aggregates.
     */
    private fun getForegroundPackage(): String? {
        val endTime = System.currentTimeMillis()
        val startTime = endTime - 1000 * 60 // Look back 1 minute

        val events = usageStatsManager.queryEvents(startTime, endTime)
        var latestPackage: String? = null
        var latestTime = 0L

        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            // ACTIVITY_RESUMED means the app came to the foreground
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                if (event.timeStamp > latestTime) {
                    latestTime = event.timeStamp
                    latestPackage = event.packageName
                }
            }
        }

        return latestPackage
    }
}
