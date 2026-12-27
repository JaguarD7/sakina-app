package com.sakina.app.sakina.mosque

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles the 1-tap "Restore Sound" button directly from the Mosque Guard notification.
 */
class MosqueActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_RESTORE_SOUND = "com.sakina.app.sakina.ACTION_RESTORE_SOUND"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == ACTION_RESTORE_SOUND) {
            MosqueSilentStore.restorePreviousSoundMode(context)
            MosqueMonitorService.refreshNotification(context)
        }
    }
}
