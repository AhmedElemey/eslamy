package com.eslamy.eslamy

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import org.json.JSONArray
import org.json.JSONObject

/**
 * Home-screen widget that rotates between the content kinds the user has
 * switched on in-app (WidgetCustomizationPage): next prayer, ayah of the day,
 * dua of the day and Hijri date.
 *
 * The app writes the coming weeks' content in one go (WidgetTimeline on the
 * Flutter side). This class picks what applies right now and sets an alarm for
 * the next prayer or midnight, whichever is first, to draw itself again. So
 * the widget is right even if the app isn't opened for days.
 */
class EslamyWidgetProvider : HomeWidgetProvider() {

    private enum class Kind(val key: String) {
        PRAYER("prayer"),
        AYAH("ayah"),
        DUA("dua"),
        HIJRI("hijri"),
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_REFRESH, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED ->
                draw(context, allIds(context))
            ACTION_NEXT -> {
                val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0)
                if (id !in allIds(context)) return
                advance(context, id)
                draw(context, intArrayOf(id))
            }
            AppWidgetManager.ACTION_APPWIDGET_UPDATE -> {
                // Only the system's own periodic update moves on to the next
                // kind. New data from the app must not: it arrives in bursts.
                if (!intent.hasExtra(HomeWidgetPlugin.TRIGGERED_FROM_HOME_WIDGET)) {
                    intent.getIntArrayExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS)
                        ?.forEach { rotateIfDue(context, it) }
                }
                super.onReceive(context, intent)
            }
            else -> super.onReceive(context, intent)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) = draw(context, appWidgetIds)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = draw(context, intArrayOf(appWidgetId))

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        rotation(context).edit().apply {
            appWidgetIds.forEach { remove("kind_$it").remove("at_$it") }
        }.apply()
    }

    override fun onDisabled(context: Context) {
        alarms(context).cancel(refreshIntent(context))
    }

    private fun draw(context: Context, ids: IntArray) {
        if (ids.isEmpty()) return
        val manager = AppWidgetManager.getInstance(context)
        val data = HomeWidgetPlugin.getData(context)
        val now = System.currentTimeMillis()
        val timeline = data.getString("widget_timeline", null)?.let {
            runCatching { Timeline(JSONObject(it), now) }.getOrNull()
        }
        ids.forEach { id ->
            manager.updateAppWidget(id, views(context, manager, id, data, timeline, now))
        }
        scheduleRefresh(context, timeline?.next?.time, now)
    }

    private fun views(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        data: SharedPreferences,
        timeline: Timeline?,
        now: Long,
    ): RemoteViews {
        val kinds = enabledKinds(data).filter { timeline?.has(it.key) == true }
        if (timeline == null || kinds.isEmpty()) {
            return RemoteViews(context.packageName, R.layout.eslamy_widget_layout).apply {
                setViewVisibility(R.id.eslamy_widget_header, View.GONE)
                setTextViewText(
                    R.id.eslamy_widget_primary,
                    context.getString(R.string.eslamy_widget_empty),
                )
                setViewVisibility(R.id.eslamy_widget_secondary, View.GONE)
                setOnClickPendingIntent(R.id.eslamy_widget_root, launchIntent(context, null))
            }
        }

        val kind = kinds[rotation(context).getInt("kind_$id", 0) % kinds.size]
        val (width, height) = size(context, manager, id)
        val views = if (kind == Kind.PRAYER) {
            prayerViews(context, timeline, width, height, now)
        } else {
            RemoteViews(context.packageName, R.layout.eslamy_widget_layout).apply {
                val text = timeline.today!!.getJSONArray(kind.key)
                setTextViewText(R.id.eslamy_widget_kicker, text.getString(0))
                setTextViewText(R.id.eslamy_widget_primary, timeline.digits(text.getString(1)))
                setTextViewText(R.id.eslamy_widget_secondary, timeline.digits(text.getString(2)))
                val secondary = text.getString(2).isNotEmpty() && height >= 80
                show(R.id.eslamy_widget_secondary, secondary)
                // The text shrinks to fit, and past its smallest size it has to
                // end with "…" rather than be cut through the middle of a line.
                val room = height - 36 - (if (height >= HEADER_FROM) 28 else 0)
                val line = 22 * context.resources.configuration.fontScale
                val lines = (room - if (secondary) line else 0f) / line
                setInt(R.id.eslamy_widget_primary, "setMaxLines", lines.toInt().coerceAtLeast(1))
            }
        }
        return views.apply {
            setInt(
                R.id.eslamy_widget_root,
                "setLayoutDirection",
                if (timeline.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR,
            )
            setTextViewText(
                R.id.eslamy_widget_date,
                timeline.digits(timeline.today?.getString("date") ?: ""),
            )
            show(R.id.eslamy_widget_header, height >= HEADER_FROM)
            show(R.id.eslamy_widget_next, kinds.size > 1)
            setOnClickPendingIntent(R.id.eslamy_widget_next, nextIntent(context, id))
            setOnClickPendingIntent(R.id.eslamy_widget_root, launchIntent(context, kind))
        }
    }

    private fun prayerViews(
        context: Context,
        timeline: Timeline,
        width: Int,
        height: Int,
        now: Long,
    ) = RemoteViews(context.packageName, R.layout.eslamy_widget_prayer_layout).apply {
        val next = timeline.next!!
        setTextViewText(R.id.eslamy_widget_kicker, timeline.json.getString("next"))
        setTextViewText(
            R.id.eslamy_widget_primary,
            "${timeline.names.getString(next.index)} ${timeline.clock(next.time, period = true)}",
        )

        val roomy = height >= 170 && width >= 220
        if (roomy) {
            setTextViewTextSize(R.id.eslamy_widget_primary, TypedValue.COMPLEX_UNIT_SP, 24f)
            setTextViewTextSize(R.id.eslamy_widget_countdown, TypedValue.COMPLEX_UNIT_SP, 15f)
            setTextViewText(
                R.id.eslamy_widget_secondary,
                timeline.digits(timeline.today!!.getJSONArray("hijri").getString(1)),
            )
        }
        show(R.id.eslamy_widget_secondary, roomy)
        if (height < HEADER_FROM) {
            // Two rows only just fit here.
            setTextViewTextSize(R.id.eslamy_widget_primary, TypedValue.COMPLEX_UNIT_SP, 16f)
            val density = context.resources.displayMetrics.density
            val side = (14 * density).toInt()
            val edge = (6 * density).toInt()
            setViewPadding(R.id.eslamy_widget_root, side, edge, side, edge)
        }

        show(R.id.eslamy_widget_countdown, width >= 220)
        setChronometerCountDown(R.id.eslamy_widget_countdown, true)
        setChronometer(
            R.id.eslamy_widget_countdown,
            SystemClock.elapsedRealtime() + next.time - now,
            timeline.json.getString("left"),
            true,
        )

        show(R.id.eslamy_widget_schedule, height >= 90)
        removeAllViews(R.id.eslamy_widget_schedule)
        val times = next.day.getJSONArray("times")
        for (i in 0 until times.length()) {
            val layout = if (i == next.index) {
                R.layout.eslamy_widget_prayer_next
            } else {
                R.layout.eslamy_widget_prayer
            }
            addView(
                R.id.eslamy_widget_schedule,
                RemoteViews(context.packageName, layout).apply {
                    setTextViewText(R.id.eslamy_widget_prayer_name, timeline.names.getString(i))
                    setTextViewText(R.id.eslamy_widget_prayer_time, timeline.clock(times.getLong(i)))
                },
            )
        }
    }

    private class NextPrayer(val day: JSONObject, val index: Int, val time: Long)

    /** What the app wrote (WidgetTimeline.build), looked at from [now]. */
    private class Timeline(val json: JSONObject, now: Long) {
        val rtl: Boolean = json.getBoolean("rtl")
        val names: JSONArray = json.getJSONArray("names")
        val today: JSONObject?
        val next: NextPrayer?

        init {
            val days = json.getJSONArray("days")
            val all = (0 until days.length()).map { days.getJSONObject(it) }
            val key = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
            today = all.find { it.getString("day") == key }
            next = all.firstNotNullOfOrNull { day ->
                val times = day.getJSONArray("times")
                (0 until times.length()).find { times.getLong(it) > now }
                    ?.let { NextPrayer(day, it, times.getLong(it)) }
            }
        }

        fun has(kind: String) =
            today != null && if (kind == Kind.PRAYER.key) next != null else today.has(kind)

        fun clock(time: Long, period: Boolean = false): String {
            val at = Calendar.getInstance().apply { timeInMillis = time }
            val hour = (at.get(Calendar.HOUR_OF_DAY) + 11) % 12 + 1
            val text = digits("$hour:${at.get(Calendar.MINUTE).toString().padStart(2, '0')}")
            if (!period) return text
            val half = if (at.get(Calendar.AM_PM) == Calendar.AM) "am" else "pm"
            return "$text ${json.getString(half)}"
        }

        /**
         * The countdown is drawn by the system, with the phone's own digits.
         * In Arabic, write the other numbers the same way so they match.
         */
        fun digits(text: String): String {
            val zero = DecimalFormatSymbols.getInstance(Locale.getDefault()).zeroDigit
            if (!rtl || zero == '0') return text
            return text.map { if (it in '0'..'9') zero + (it - '0') else it }.joinToString("")
        }
    }

    /** The kinds chosen in the app, or all of them before it has said. */
    private fun enabledKinds(data: SharedPreferences): List<Kind> {
        val keys = data.getString("widget_enabled_kinds", null)?.split(",") ?: return Kind.entries
        return Kind.entries.filter { it.key in keys }.ifEmpty { Kind.entries }
    }

    private fun rotation(context: Context) =
        context.getSharedPreferences("eslamy_widget_rotation", Context.MODE_PRIVATE)

    private fun rotateIfDue(context: Context, id: Int) {
        val prefs = rotation(context)
        val now = System.currentTimeMillis()
        if (!prefs.contains("at_$id")) {
            // Just added: stay on the first kind for a full turn.
            prefs.edit().putLong("at_$id", now).apply()
        } else if (now - prefs.getLong("at_$id", now) >= ROTATE_AFTER_MS) {
            advance(context, id)
        }
    }

    private fun advance(context: Context, id: Int) {
        val prefs = rotation(context)
        // Wraps where every possible number of enabled kinds (1 to 4) does.
        prefs.edit()
            .putInt("kind_$id", (prefs.getInt("kind_$id", 0) + 1) % 12)
            .putLong("at_$id", System.currentTimeMillis())
            .apply()
    }

    /** The widget's current width and height in dp. */
    private fun size(context: Context, manager: AppWidgetManager, id: Int): Pair<Int, Int> {
        val options = manager.getAppWidgetOptions(id)
        val portrait =
            context.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val width = options.getInt(
            if (portrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH
            else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH,
        )
        val height = options.getInt(
            if (portrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT
            else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
        )
        // Some launchers don't report a size until the widget is resized.
        return Pair(if (width > 0) width else 300, if (height > 0) height else 160)
    }

    private fun RemoteViews.show(id: Int, visible: Boolean) =
        setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)

    /** Draws again when the next prayer or the next day begins. */
    private fun scheduleRefresh(context: Context, nextPrayer: Long?, now: Long) {
        val midnight = Calendar.getInstance().apply {
            timeInMillis = now
            add(Calendar.DAY_OF_MONTH, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val at = minOf(midnight, nextPrayer ?: midnight) + 500
        val alarms = alarms(context)
        val intent = refreshIntent(context)
        // RTC, not RTC_WAKEUP: with the screen off nobody sees the widget, and
        // the alarm still arrives as soon as the phone wakes up.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
            alarms.setExact(AlarmManager.RTC, at, intent)
        } else {
            alarms.setWindow(AlarmManager.RTC, at, 10 * 60 * 1000L, intent)
        }
    }

    private fun alarms(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun allIds(context: Context): IntArray = AppWidgetManager.getInstance(context)
        .getAppWidgetIds(ComponentName(context, EslamyWidgetProvider::class.java))

    /** Handled by WidgetSyncBootstrapper, which opens the page for [kind]. */
    private fun launchIntent(context: Context, kind: Kind?): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            kind?.let { Uri.parse("eslamy://widget/${it.key}") },
        )

    private fun refreshIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, EslamyWidgetProvider::class.java).setAction(ACTION_REFRESH),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun nextIntent(context: Context, id: Int): PendingIntent = PendingIntent.getBroadcast(
        context,
        id,
        Intent(context, EslamyWidgetProvider::class.java)
            .setAction(ACTION_NEXT)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private companion object {
        const val ACTION_REFRESH = "com.eslamy.eslamy.widget.REFRESH"
        const val ACTION_NEXT = "com.eslamy.eslamy.widget.NEXT"

        /** Height in dp from which there is room for the title row. */
        const val HEADER_FROM = 130

        /** Just under the system's 30-minute update period, which can drift. */
        const val ROTATE_AFTER_MS = 25 * 60 * 1000L
    }
}
