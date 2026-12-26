package app.fichoard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

/**
 * The one notification the app shows: which fics have news. And what the reader has been told of
 * so far, which is kept in the same breath as the notification is shown: both are done on the
 * phone's main thread without a pause between, and a check is only ever ended on that thread, so
 * neither is done without the other.
 */
object News {
    /** What a press on the notification opens the app with. */
    const val ACTION = "app.fichoard.NEWS"
    const val FICS = "fics"

    private const val CHANNEL = "new-chapters"
    private const val NOTICE = 1
    private const val FILE = "checks"
    private const val TOLD = "told"

    /** The most fics taken from a press: more than any notification of the app's names. */
    private const val MOST = 5000

    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)

    private fun kept(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** Whether the phone lets the app show it: notifications as a whole, and this kind of them. */
    fun allowed(context: Context): Boolean {
        val manager = manager(context)
        return manager.areNotificationsEnabled() &&
            manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    fun told(context: Context): String? = kept(context).getString(TOLD, null)

    fun remember(context: Context, told: String) {
        // (`commit`, not `apply`: written before this returns.)
        kept(context).edit().putString(TOLD, told).commit()
    }

    fun tell(context: Context, title: String, lines: List<String>, fics: List<String>, told: String) {
        if (allowed(context)) manager(context).notify(NOTICE, notice(context, title, lines, fics))
        remember(context, told)
    }

    /** Takes it away, and what was told with it. */
    fun forget(context: Context) {
        manager(context).cancel(NOTICE)
        kept(context).edit().remove(TOLD).commit()
    }

    private fun notice(context: Context, title: String, lines: List<String>, fics: List<String>): Notification {
        // (Made again each time: it changes nothing once it is there, but for its name.)
        manager(context).createNotificationChannel(
            NotificationChannel(CHANNEL, context.getString(R.string.news_channel), NotificationManager.IMPORTANCE_DEFAULT),
        )
        val open = Intent(context, MainActivity::class.java)
            .setAction(ACTION)
            .putExtra(FICS, fics.toTypedArray())
        val style = Notification.InboxStyle()
        lines.forEach { style.addLine(it) }
        return Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(context.getColor(R.color.chosen))
            .setContentTitle(title)
            .setContentText(lines.joinToString(", "))
            .setStyle(style)
            .setAutoCancel(true)
            // Nothing of it on a locked phone: what someone reads is nobody else's business.
            .setVisibility(Notification.VISIBILITY_SECRET)
            .setContentIntent(
                PendingIntent.getActivity(
                    context,
                    NOTICE,
                    open,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            .build()
    }

    /**
     * The fics of a pressed notification, or null when there is nothing to take: the app was
     * opened by something else, or it is an old press being delivered [again] (the app rebuilt by
     * the system, or reopened from the list of recent apps).
     */
    fun ficsOf(action: String?, fics: Array<String>?, again: Boolean): List<String>? =
        if (again || action != ACTION) null else fics?.take(MOST)
}
