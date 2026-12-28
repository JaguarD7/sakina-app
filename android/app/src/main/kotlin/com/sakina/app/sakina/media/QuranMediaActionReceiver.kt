package com.sakina.app.sakina.media

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class QuranMediaActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        when (intent?.action) {
            QuranMediaService.ACTION_PREV -> QuranMediaHandler.dispatchAction("previous")
            QuranMediaService.ACTION_PLAY_PAUSE -> QuranMediaHandler.dispatchAction("playPause")
            QuranMediaService.ACTION_NEXT -> QuranMediaHandler.dispatchAction("next")
            QuranMediaService.ACTION_STOP -> {
                QuranMediaHandler.dispatchAction("stop")
                QuranMediaService.stop(context)
            }
        }
    }
}
