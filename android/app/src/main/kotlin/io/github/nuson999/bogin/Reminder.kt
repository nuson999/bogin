package io.github.nuson999.bogin

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/**
 * One reminder a day at the chosen hour, and only when there is something to review.
 * Each alarm sets the next one. Android may deliver it up to an hour late, which
 * saves battery and needs no exact-alarm permission.
 */
object Reminder {
    private const val CHANNEL = "reminder"
    private const val ID = 1

    /** The learner is looking at the app, so there is nothing to remind them of. */
    @Volatile
    var appOpen = false

    private fun store(c: Context) = c.getSharedPreferences("reminder", Context.MODE_PRIVATE)
    private fun manager(c: Context) = c.getSystemService(NotificationManager::class.java)

    fun allowed(c: Context): Boolean {
        val m = manager(c)
        if (!m.areNotificationsEnabled()) return false
        return Build.VERSION.SDK_INT < 26 ||
            m.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    /** [hour] null turns it off. [from] is when cards will be waiting, null for never. */
    fun save(c: Context, hour: Int?, from: Long?) {
        store(c).edit()
            .putInt("hour", hour ?: -1)
            .putLong("from", from ?: Long.MAX_VALUE)
            .apply()
        schedule(c)
        if (hour == null) clear(c)
    }

    fun schedule(c: Context) {
        val alarms = c.getSystemService(AlarmManager::class.java)
        val intent = PendingIntent.getBroadcast(
            c, 0, Intent(c, ReminderReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val hour = store(c).getInt("hour", -1)
        if (hour < 0) {
            alarms.cancel(intent)
            return
        }
        val at = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at.timeInMillis, intent)
    }

    fun ring(c: Context) {
        val s = store(c)
        val waiting = System.currentTimeMillis() >= s.getLong("from", Long.MAX_VALUE)
        if (s.getInt("hour", -1) < 0 || !waiting || appOpen || !allowed(c)) return
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager(c).createNotificationChannel(
                NotificationChannel(
                    CHANNEL, c.getString(R.string.reminder_channel),
                    NotificationManager.IMPORTANCE_DEFAULT,
                )
            )
            Notification.Builder(c, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
        }
        val open = PendingIntent.getActivity(
            c, 0, c.packageManager.getLaunchIntentForPackage(c.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager(c).notify(
            ID,
            builder.setSmallIcon(R.drawable.ic_reminder)
                .setColor(c.getColor(R.color.ic_launcher_background))
                .setContentTitle(c.getString(R.string.reminder_title))
                .setContentText(c.getString(R.string.reminder_text))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }

    fun clear(c: Context) = manager(c).cancel(ID)
}

/** Hears the alarm, and the events after which Android has dropped or misplaced it. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Our own alarm carries no action.
        if (intent.action == null) Reminder.ring(context)
        Reminder.schedule(context)
    }
}
