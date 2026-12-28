package com.sakina.app.sakina.media

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder
import androidx.core.content.ContextCompat
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R

/**
 * Native Android foreground service providing lock-screen & notification media
 * controls for continuous Quran recitation with zero extra Gradle dependencies.
 */
class QuranMediaService : Service() {
    companion object {
        const val CHANNEL_ID = "sakina_quran_playback"
        const val NOTIFICATION_ID = 4208

        const val ACTION_UPDATE = "com.sakina.app.sakina.media.ACTION_UPDATE"
        const val ACTION_STOP_SERVICE = "com.sakina.app.sakina.media.ACTION_STOP_SERVICE"
        const val ACTION_PREV = "com.sakina.app.sakina.media.ACTION_PREV"
        const val ACTION_PLAY_PAUSE = "com.sakina.app.sakina.media.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.sakina.app.sakina.media.ACTION_NEXT"
        const val ACTION_STOP = "com.sakina.app.sakina.media.ACTION_STOP"

        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_PLAYING = "isPlaying"

        fun update(context: Context, title: String, subtitle: String, isPlaying: Boolean) {
            val intent = Intent(context, QuranMediaService::class.java).apply {
                action = ACTION_UPDATE
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_SUBTITLE, subtitle)
                putExtra(EXTRA_PLAYING, isPlaying)
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, QuranMediaService::class.java).apply {
                action = ACTION_STOP_SERVICE
            }
            try {
                context.stopService(intent)
            } catch (_: Exception) {}
        }
    }

    private var mediaSession: MediaSession? = null
    private var currentTitle: String = "القرآن الكريم"
    private var currentSubtitle: String = "سكينة"
    private var isPlaying: Boolean = false

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
        mediaSession = MediaSession(this, "SakinaQuranSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    QuranMediaHandler.dispatchAction("playPause")
                }

                override fun onPause() {
                    QuranMediaHandler.dispatchAction("playPause")
                }

                override fun onSkipToNext() {
                    QuranMediaHandler.dispatchAction("next")
                }

                override fun onSkipToPrevious() {
                    QuranMediaHandler.dispatchAction("previous")
                }

                override fun onStop() {
                    QuranMediaHandler.dispatchAction("stop")
                }
            })
            isActive = true
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_SERVICE -> {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                currentTitle = intent.getStringExtra(EXTRA_TITLE) ?: currentTitle
                currentSubtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: currentSubtitle
                isPlaying = intent.getBooleanExtra(EXTRA_PLAYING, false)
            }
        }

        updateSessionMetadata()
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "تلاوة القرآن الكريم",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "التحكم في تشغيل تلاوة القرآن من شاشة القفل"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    private fun updateSessionMetadata() {
        val session = mediaSession ?: return
        session.setMetadata(
            MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, currentTitle)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, currentSubtitle)
                .build()
        )
        val state = if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED
        val actions = PlaybackState.ACTION_PLAY or
            PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY_PAUSE or
            PlaybackState.ACTION_SKIP_TO_NEXT or
            PlaybackState.ACTION_SKIP_TO_PREVIOUS or
            PlaybackState.ACTION_STOP
        session.setPlaybackState(
            PlaybackState.Builder()
                .setActions(actions)
                .setState(state, PlaybackState.PLAYBACK_POSITION_UNKNOWN, if (isPlaying) 1f else 0f)
                .build()
        )
    }

    private fun actionPendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, QuranMediaActionReceiver::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun buildNotification(): Notification {
        val openAppIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val playPauseIcon = if (isPlaying) {
            android.R.drawable.ic_media_pause
        } else {
            android.R.drawable.ic_media_play
        }
        val playPauseLabel = if (isPlaying) "إيقاف مؤقت" else "تشغيل"

        val style = Notification.MediaStyle()
            .setMediaSession(mediaSession?.sessionToken)
            .setShowActionsInCompactView(0, 1, 2)

        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(currentTitle)
            .setContentText(currentSubtitle)
            .setContentIntent(openAppIntent)
            .setOngoing(isPlaying)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setStyle(style)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_previous,
                    "السابق",
                    actionPendingIntent(ACTION_PREV, 1)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    playPauseIcon,
                    playPauseLabel,
                    actionPendingIntent(ACTION_PLAY_PAUSE, 2)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_next,
                    "التالي",
                    actionPendingIntent(ACTION_NEXT, 3)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "إغلاق",
                    actionPendingIntent(ACTION_STOP, 4)
                ).build()
            )
            .build()
    }

    override fun onDestroy() {
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
