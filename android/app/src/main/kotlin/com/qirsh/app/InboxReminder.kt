package com.qirsh.app

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.time.LocalTime
import java.time.ZonedDateTime

/**
 * The Inbox Reminders the quick entry box schedules itself (ADR 0067). Qirsh plans them only
 * while it runs, so a line typed while none is planned would wait in silence.
 */
class InboxReminder : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == REMIND) show(context) else setAgain(context)
    }

    private fun show(context: Context) {
        val told = store(context)
        if (context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
            android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU
        ) return
        val manager = NotificationManagerCompat.from(context)
        // The same channel as every other Reminder.
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, told.getString("channel", "Qirsh"), NotificationManager.IMPORTANCE_DEFAULT),
        )
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE,
        )
        manager.notify(
            NOTICE,
            NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_quick_entry)
                .setContentTitle(told.getString("title", "Qirsh"))
                .setContentText(told.getString("body", null))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    companion object {
        private const val REMIND = "com.qirsh.app.REMIND"
        private const val CHANNEL = "reminders"
        private const val NOTICE = 0x51525348

        private fun store(context: Context) = context.getSharedPreferences("inbox_reminders", Context.MODE_PRIVATE)

        private fun saved(context: Context, key: String) =
            store(context).getString(key, null).orEmpty().split(' ').filter { it.isNotEmpty() }

        /** Those the box scheduled go. */
        private fun cancel(context: Context) {
            for (slot in saved(context, "own").indices) alarms(context).cancel(alarm(context, slot))
            NotificationManagerCompat.from(context).cancel(NOTICE)
            store(context).edit().remove("own").commit()
        }

        /** Qirsh has planned its own Reminders now. They don't know of a line it hasn't read yet. */
        fun plan(context: Context, told: Map<String, Any?>) {
            if (QuickLines(context).isEmpty) cancel(context)
            store(context).edit()
                .putString("times", (told["times"] as? List<*>).orEmpty().joinToString(" "))
                .putString("planned", (told["planned"] as? List<*>).orEmpty().joinToString(" "))
                .putString("title", told["title"] as? String)
                .putString("body", told["body"] as? String)
                .putString("channel", told["channel"] as? String)
                .commit()
        }

        /** The last line was read, and Qirsh's own plan already covers it: the same plan isn't sent again. */
        fun handOver(context: Context) {
            val now = System.currentTimeMillis()
            if (QuickLines(context).isEmpty && saved(context, "planned").any { it.toLong() > now }) cancel(context)
        }

        /** Schedules the next of each time of day, unless a Reminder is still to come. */
        fun remindIfNone(context: Context) {
            val now = System.currentTimeMillis()
            if ((saved(context, "planned") + saved(context, "own")).any { it.toLong() > now }) return
            val today = ZonedDateTime.now()
            val own = saved(context, "times").map {
                val at = today.with(LocalTime.parse(it))
                (if (at.isAfter(today)) at else today.plusDays(1).with(LocalTime.parse(it))).toInstant().toEpochMilli()
            }
            store(context).edit().putString("own", own.joinToString(" ")).commit()
            setAgain(context)
        }

        /** Alarms don't survive a restart or an update. */
        private fun setAgain(context: Context) {
            saved(context, "own").forEachIndexed { slot, at ->
                // Inexact, as every Reminder (ADR 0024).
                if (at.toLong() > System.currentTimeMillis()) {
                    alarms(context).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at.toLong(), alarm(context, slot))
                }
            }
        }

        private fun alarms(context: Context) = context.getSystemService(AlarmManager::class.java)

        private fun alarm(context: Context, slot: Int) = PendingIntent.getBroadcast(
            context, slot, Intent(context, InboxReminder::class.java).setAction(REMIND),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }
}
