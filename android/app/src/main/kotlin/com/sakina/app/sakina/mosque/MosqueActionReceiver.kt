package com.sakina.app.sakina.mosque

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles the 1-tap "Restore Sound" button directly from the Mosque Guard notification.
 * Records a manual override for the current mosque visit so the service doesn't immediately
 * re-silence the phone until the user leaves and re-enters the mosque zone.
 */
class MosqueActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_RESTORE_SOUND = "com.sakina.app.sakina.ACTION_RESTORE_SOUND"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == ACTION_RESTORE_SOUND) {
            MosqueSilentStore.restorePreviousSoundMode(
                context = context,
                isManualOverride = true,
                notify = false
            )
            MosqueMonitorService.refreshNotification(context)
        }
    }
}
