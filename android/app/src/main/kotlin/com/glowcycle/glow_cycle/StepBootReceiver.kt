package com.glowcycle.glow_cycle

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restarts offline 24/7 step tracking automatically after phone reboot or app update,
 * resetting the cumulative sensor baseline so historical SQLite records stay accurate.
 */
class StepBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED) {
            StepDatabaseHelper.getInstance(context).clearCounterBaselineOnBoot()
        }
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            val db = StepDatabaseHelper.getInstance(context)
            if (db.isBackgroundTrackingEnabled()) {
                try {
                    StepTrackingService.start(context)
                } catch (_: Exception) {
                    // Android 14+ may restrict FGS start from some backgrounds if permission missing
                }
            }
        }
    }
}
