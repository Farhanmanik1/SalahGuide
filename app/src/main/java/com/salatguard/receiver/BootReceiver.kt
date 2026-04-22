package com.salatguard.receiver

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.salatguard.work.WorkScheduler
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

/**
 * BroadcastReceiver that listens for device boot completion.
 *
 * Android kills all WorkManager jobs when the device reboots. This receiver
 * re-schedules the daily prayer sync and triggers an immediate sync to
 * re-populate today's prayer triggers.
 *
 * Requires: android.permission.RECEIVE_BOOT_COMPLETED in AndroidManifest.xml
 *
 * Hilt injection is supported in @AndroidEntryPoint BroadcastReceivers.
 */
@AndroidEntryPoint
class BootReceiver : BroadcastReceiver() {

    @Inject
    lateinit var workScheduler: WorkScheduler

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            Log.d("BootReceiver", "Boot completed — re-scheduling WorkManager")
            // Re-schedule the nightly periodic sync
            workScheduler.scheduleDailySync()
            // Trigger immediate fetch so today's prayer triggers are set up
            workScheduler.scheduleImmediateSync()
        }
    }
}
