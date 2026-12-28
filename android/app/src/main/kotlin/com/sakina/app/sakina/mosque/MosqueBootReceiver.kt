package com.sakina.app.sakina.mosque

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Automatically restarts MosqueMonitorService after device reboot or app update
 * whenever the user has Mosque Auto-Silent enabled.
 */
class MosqueBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            if (MosqueSilentStore.isEnabled(context) &&
                MosqueSilentStore.hasLocationPermission(context)
            ) {
                try {
                    MosqueMonitorService.checkNow(context)
                } catch (_: Exception) {
                    // Android 12+ may restrict background FGS start from some states;
                    // MainActivity.onResume() will also trigger checkNow() when opened.
                }
            }
        }
    }
}
