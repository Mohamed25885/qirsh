package com.qirsh.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Keeps Qirsh running while it reads a receipt, after the user leaves it (ADR 0061). It does no
 * work itself: the queue in Dart does, and carries on from what it saved if this ends early.
 */
class ReadingService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notice = intent?.getStringExtra(NOTICE) ?: "Qirsh"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    intent?.getStringExtra(CHANNEL_NAME) ?: "Qirsh",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val shown = NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(notice)
            .setOngoing(true)
            .build()
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE
        } else {
            0
        }
        try {
            ServiceCompat.startForeground(this, 1, shown, type)
            started = true
            if (stopAsked) stopSelf()
        } catch (e: IllegalStateException) {
            stopSelf()
        }
        return START_NOT_STICKY
    }

    /** Swiped away, the queue is gone with the app: nothing is being read any more. */
    override fun onTaskRemoved(rootIntent: Intent?) = stopSelf()

    override fun onDestroy() {
        started = false
        super.onDestroy()
    }

    /** Android 14 and later: the time is up, and not stopping now would be a crash. */
    override fun onTimeout(startId: Int) = stopSelf()

    companion object {
        const val NOTICE = "notice"
        const val CHANNEL_NAME = "channel"

        /** Whether it shows its notice, and whether it was told to stop before it did. */
        var started = false
        var stopAsked = false
        private const val CHANNEL = "reading_now"
    }
}
