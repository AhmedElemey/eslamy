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
import android.text.SpannableString
import android.text.Spanned
import android.text.style.RelativeSizeSpan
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
 * dua of the day and Hijri date. All of them are handed to the home screen
 * together, which turns the pages by itself (eslamy_widget_flipper.xml).
 *
 * The app writes the coming weeks' content in one go (WidgetTimeline on the
 * Flutter side). This class picks what applies right now and sets an alarm for
 * the next prayer or midnight, whichever is first, to draw itself again. So
 * the widget is right even if the app isn't opened for days.
 */
open class EslamyWidgetProvider : HomeWidgetProvider() {

    /**
     * Stays on the prayer times, whatever is switched on in the app, instead of
     * rotating. The arrows still reach the other kinds.
     */
    protected open val prayerFirst = false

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
            ACTION_NEXT, ACTION_BACK -> {
                val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0)
                if (id !in allIds(context)) return
                // The page the arrow is on: the home screen turns them without
                // telling us which one it has reached.
                val from = Kind.entries.find { it.key == intent.data?.lastPathSegment }
                advance(context, id, from, if (intent.action == ACTION_NEXT) 1 else -1)
                draw(context, intArrayOf(id))
            }
            AppWidgetManager.ACTION_APPWIDGET_UPDATE -> {
                // Only the system's own periodic update goes back to the prayers.
                // New data from the app must not: it arrives in bursts.
                if (prayerFirst && !intent.hasExtra(HomeWidgetPlugin.TRIGGERED_FROM_HOME_WIDGET)) {
                    intent.getIntArrayExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS)
                        ?.forEach { backToPrayersIfDue(context, it) }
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
            appWidgetIds.forEach { remove("shown_$it").remove("chosen_$it").remove("at_$it") }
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
        val timeline = timeline(data, now)
        ids.forEach { id ->
            manager.updateAppWidget(id, views(context, manager, id, data, timeline, now))
        }
        scheduleRefresh(context, timeline?.next?.time, now)
    }

    private fun timeline(data: SharedPreferences, now: Long): Timeline? =
        data.getString("widget_timeline", null)?.let {
            runCatching { Timeline(JSONObject(it), now) }.getOrNull()
        }

    private fun views(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        data: SharedPreferences,
        timeline: Timeline?,
        now: Long,
    ): RemoteViews {
        val kinds = kinds(data, timeline)
        if (timeline == null || kinds.isEmpty()) return card(context, false, emptyPage(context))

        if (!prayerFirst) showNewlyChosen(context, id, enabledKinds(data), kinds)
        val first = kinds.indexOf(shownKind(context, id, kinds))
        val arrows = kinds.size > 1
        fun page(kind: Kind) = page(context, manager, id, kind, data, timeline, arrows, now)
        val seconds = data.getString("widget_turn_seconds", null)?.toIntOrNull() ?: TURN_SECONDS
        if (prayerFirst || !arrows || seconds <= 0) {
            return card(context, timeline.rtl, page(kinds[first]))
        }

        // A new flipper every time, so a page that was just chosen with the
        // arrows gets its full turn.
        val flipper = RemoteViews(context.packageName, R.layout.eslamy_widget_flipper)
        flipper.setInt(R.id.eslamy_widget_flipper, "setFlipInterval", seconds * 1000)
        (kinds.drop(first) + kinds.take(first)).forEach {
            flipper.addView(R.id.eslamy_widget_flipper, page(it))
        }
        return card(context, timeline.rtl, flipper)
    }

    private fun card(context: Context, rtl: Boolean, content: RemoteViews) =
        RemoteViews(context.packageName, R.layout.eslamy_widget_card).apply {
            direction(R.id.eslamy_widget_card, rtl)
            // Not autoMirrored: a widget that is already on screen keeps the old
            // direction when the app's language changes.
            setImageViewResource(
                R.id.eslamy_widget_pattern,
                if (rtl) R.drawable.eslamy_widget_pattern_rtl else R.drawable.eslamy_widget_pattern,
            )
            removeAllViews(R.id.eslamy_widget_pages)
            addView(R.id.eslamy_widget_pages, content)
        }

    private fun RemoteViews.direction(view: Int, rtl: Boolean) = setInt(
        view,
        "setLayoutDirection",
        if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR,
    )

    private fun emptyPage(context: Context) =
        RemoteViews(context.packageName, R.layout.eslamy_widget_short_layout).apply {
            show(R.id.eslamy_widget_back, false)
            show(R.id.eslamy_widget_next, false)
            show(R.id.eslamy_widget_text, false)
            show(R.id.eslamy_widget_primary, true)
            setTextViewTextSize(R.id.eslamy_widget_primary, TypedValue.COMPLEX_UNIT_SP, 16f)
            setTextViewText(
                R.id.eslamy_widget_primary,
                context.getString(R.string.eslamy_widget_empty),
            )
            setViewVisibility(R.id.eslamy_widget_secondary, View.GONE)
            setOnClickPendingIntent(R.id.eslamy_widget_root, launchIntent(context, null))
        }

    private fun page(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        kind: Kind,
        data: SharedPreferences,
        timeline: Timeline,
        arrows: Boolean,
        now: Long,
    ): RemoteViews {
        val (width, height) = size(context, manager, id)
        val views = if (kind == Kind.PRAYER) {
            prayerViews(context, data, timeline, width, height, arrows, now)
        } else {
            textViews(context, kind, timeline, width, height, arrows)
        }
        return views.apply {
            direction(R.id.eslamy_widget_root, timeline.rtl)
            setOnClickPendingIntent(R.id.eslamy_widget_root, launchIntent(context, kind))
            // In the title row, or on both sides of a widget too short for one.
            show(R.id.eslamy_widget_nav, arrows)
            val rtl = timeline.rtl
            arrow(context, id, kind, R.id.eslamy_widget_back, ACTION_BACK, arrows, left = !rtl)
            arrow(context, id, kind, R.id.eslamy_widget_next, ACTION_NEXT, arrows, left = rtl)
        }
    }

    private fun RemoteViews.arrow(
        context: Context,
        id: Int,
        kind: Kind,
        view: Int,
        action: String,
        visible: Boolean,
        left: Boolean,
    ) {
        show(view, visible)
        setImageViewResource(
            view,
            if (left) R.drawable.eslamy_widget_chevron_left else R.drawable.eslamy_widget_chevron_right,
        )
        setOnClickPendingIntent(view, moveIntent(context, id, kind, action))
    }

    private fun textViews(
        context: Context,
        kind: Kind,
        timeline: Timeline,
        width: Int,
        height: Int,
        arrows: Boolean,
    ) = RemoteViews(
        context.packageName,
        if (height >= HEADER_FROM) R.layout.eslamy_widget_layout else R.layout.eslamy_widget_short_layout,
    ).apply {
        val today = timeline.today!!
        val text = today.getJSONArray(kind.key)
        val header = height >= HEADER_FROM
        val secondary = text.getString(2).isNotEmpty() && height >= 80
        if (header) {
            setTextViewText(R.id.eslamy_widget_title, text.getString(0))
            show(R.id.eslamy_widget_date, !arrows || width >= 270)
            setTextViewText(R.id.eslamy_widget_date, timeline.digits(today.getString("date")))
        }
        show(R.id.eslamy_widget_secondary, secondary)
        setTextViewText(R.id.eslamy_widget_secondary, timeline.digits(text.getString(2)))

        val arabic = kind == Kind.AYAH || kind == Kind.DUA
        show(R.id.eslamy_widget_text, arabic)
        show(R.id.eslamy_widget_primary, !arabic)
        if (arabic) {
            val room = height - 26 - (if (header) 26 else 0) - (if (secondary) 16 else 0)
            val sides = if (header) 32 else if (arrows) 76 else 24
            setImageViewBitmap(
                R.id.eslamy_widget_text,
                ArabicTextImage.draw(context, text.getString(1), width - sides, room),
            )
            setContentDescription(R.id.eslamy_widget_text, text.getString(1))
        } else {
            // The hint to open the app is smaller, in the same view.
            val size = if (height >= 80) 26f else 20f
            setTextViewTextSize(R.id.eslamy_widget_primary, TypedValue.COMPLEX_UNIT_SP, size)
            setTextViewText(R.id.eslamy_widget_primary, timeline.digits(text.getString(1)))
        }
    }

    private fun prayerViews(
        context: Context,
        data: SharedPreferences,
        timeline: Timeline,
        width: Int,
        height: Int,
        arrows: Boolean,
        now: Long,
    ): RemoteViews {
        val next = timeline.next!!
        val today = timeline.today!!
        val tall = height >= TALL_FROM
        val city = data.getString("widget_city", null).orEmpty()
        val date = timeline.digits(today.getString("date"))
        val hijri = timeline.digits(today.getString("hijriShort"))
        val layout = if (tall) {
            R.layout.eslamy_widget_prayer_layout
        } else {
            R.layout.eslamy_widget_prayer_compact_layout
        }
        return RemoteViews(context.packageName, layout).apply {
            setTextViewText(R.id.eslamy_widget_name, timeline.names.getString(next.index))
            if (tall) {
                val time = timeline.clock(next.time, period = true)
                setTextViewText(R.id.eslamy_widget_time, time.smallerAfter(time.indexOf(' ')))
            }
            // Between the arrows of a small widget the five times would be cut
            // off, so it has the next one only.
            val nextOnly = !tall && arrows && width < 230
            setTextViewText(
                R.id.eslamy_widget_title,
                when {
                    nextOnly -> timeline.clock(next.time)
                    arrows && width < 320 -> date
                    else -> "$date · $hijri"
                },
            )
            setTextViewText(R.id.eslamy_widget_city, city)
            val twoLines = tall || height >= 78
            show(R.id.eslamy_widget_place, city.isNotEmpty() && twoLines && !nextOnly && width >= 220)

            show(R.id.eslamy_widget_countdown, twoLines && (!tall || width >= 220))
            setChronometerCountDown(R.id.eslamy_widget_countdown, true)
            setChronometer(
                R.id.eslamy_widget_countdown,
                SystemClock.elapsedRealtime() + next.time - now,
                timeline.json.getString("left"),
                true,
            )

            // Too short for both rows: the five prayers already mark the next one.
            show(R.id.eslamy_widget_summary, twoLines || nextOnly || height < 60)
            show(R.id.eslamy_widget_schedule, height >= 60 && !nextOnly)
            removeAllViews(R.id.eslamy_widget_schedule)
            val times = next.day.getJSONArray("times")
            for (i in 0 until times.length()) {
                val cell = if (i == next.index) {
                    R.layout.eslamy_widget_prayer_next
                } else {
                    R.layout.eslamy_widget_prayer
                }
                addView(
                    R.id.eslamy_widget_schedule,
                    RemoteViews(context.packageName, cell).apply {
                        show(R.id.eslamy_widget_prayer_icon, tall)
                        setImageViewResource(R.id.eslamy_widget_prayer_icon, PRAYER_ICONS[i])
                        setTextViewText(R.id.eslamy_widget_prayer_name, timeline.names.getString(i))
                        setTextViewText(R.id.eslamy_widget_prayer_time, timeline.clock(times.getLong(i)))
                    },
                )
            }
        }
    }

    /** Makes the AM/PM after a large time small. */
    private fun String.smallerAfter(index: Int): CharSequence = SpannableString(this).apply {
        if (index >= 0) setSpan(RelativeSizeSpan(0.45f), index, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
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

    /** What this widget can show now, in the order it moves through them. */
    private fun kinds(data: SharedPreferences, timeline: Timeline?): List<Kind> {
        val enabled = enabledKinds(data)
        val chosen = if (prayerFirst) (listOf(Kind.PRAYER) + enabled).distinct() else enabled
        return chosen.filter { timeline?.has(it.key) == true }
    }

    /**
     * The kind the widget starts on: the last one that was moved to, or the one
     * after it if that was switched off.
     */
    private fun shownKind(context: Context, id: Int, kinds: List<Kind>): Kind {
        val key = rotation(context).getString("shown_$id", null)
        val shown = Kind.entries.find { it.key == key } ?: return kinds.first()
        return kinds.find { it >= shown } ?: kinds.first()
    }

    /**
     * Moves to a kind that was just switched on in the app, so that the change
     * is seen at once and not only when its turn comes.
     */
    private fun showNewlyChosen(context: Context, id: Int, chosen: List<Kind>, kinds: List<Kind>) {
        val prefs = rotation(context)
        val now = chosen.joinToString(",") { it.key }
        val before = prefs.getString("chosen_$id", null)
        if (now == before) return
        prefs.edit().putString("chosen_$id", now).apply()
        if (before == null) return
        kinds.find { it.key !in before.split(",") }?.let { show(context, id, it) }
    }

    private fun show(context: Context, id: Int, kind: Kind) {
        rotation(context).edit()
            .putString("shown_$id", kind.key)
            .putLong("at_$id", System.currentTimeMillis())
            .apply()
    }

    private fun rotation(context: Context) =
        context.getSharedPreferences("eslamy_widget_rotation", Context.MODE_PRIVATE)

    /** For the prayer widget, some time after its arrows were used. */
    private fun backToPrayersIfDue(context: Context, id: Int) {
        val now = System.currentTimeMillis()
        if (now - rotation(context).getLong("at_$id", now) >= BACK_AFTER_MS) {
            show(context, id, Kind.PRAYER)
        }
    }

    /**
     * Moves [step] kinds on from the one that is on screen, or back when
     * negative, and around at the ends.
     */
    private fun advance(context: Context, id: Int, from: Kind?, step: Int) {
        val data = HomeWidgetPlugin.getData(context)
        val kinds = kinds(data, timeline(data, System.currentTimeMillis()))
        if (kinds.isEmpty()) return
        val shown = kinds.indexOf(from).takeIf { it >= 0 }
            ?: kinds.indexOf(shownKind(context, id, kinds))
        show(context, id, kinds[(shown + step).mod(kinds.size)])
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
        .getAppWidgetIds(ComponentName(context, javaClass))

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
        Intent(context, javaClass).setAction(ACTION_REFRESH),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun moveIntent(context: Context, id: Int, from: Kind, action: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, javaClass)
                .setAction(action)
                // As data and not an extra, so that every page has its own intent.
                .setData(Uri.parse("eslamy://widget/${from.key}"))
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private companion object {
        const val ACTION_REFRESH = "com.eslamy.eslamy.widget.REFRESH"
        const val ACTION_NEXT = "com.eslamy.eslamy.widget.NEXT"
        const val ACTION_BACK = "com.eslamy.eslamy.widget.BACK"

        /** Heights in dp from which there is room for the title row, and for
         * the tall prayer layout. */
        const val HEADER_FROM = 120
        const val TALL_FROM = 160

        val PRAYER_ICONS = intArrayOf(
            R.drawable.eslamy_widget_fajr,
            R.drawable.eslamy_widget_dhuhr,
            R.drawable.eslamy_widget_asr,
            R.drawable.eslamy_widget_maghrib,
            R.drawable.eslamy_widget_isha,
        )

        /** Until the app has said, the same as SettingsDatabase.getWidgetTurnSeconds. */
        const val TURN_SECONDS = 30

        /** Just under the system's 30-minute update period, which can drift. */
        const val BACK_AFTER_MS = 25 * 60 * 1000L
    }
}
