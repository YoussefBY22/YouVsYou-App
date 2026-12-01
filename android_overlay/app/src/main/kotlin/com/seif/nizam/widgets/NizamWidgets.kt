package com.seif.nizam.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import com.seif.nizam.MainActivity
import com.seif.nizam.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/** Data is written by Flutter (lib/platform_impl/real_services.dart → updateWidgets). */
private fun open(context: Context, target: String) =
    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("nizam://$target"))

private fun SharedPreferences.int(key: String) = try { getInt(key, 0) } catch (e: Exception) { getLong(key, 0L).toInt() }

/** 4x2 — today's tasks (up to 6). Tap → Tasks. */
class TodayTasksWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val rows = intArrayOf(R.id.task_0, R.id.task_1, R.id.task_2, R.id.task_3, R.id.task_4, R.id.task_5)
        val tasks = try { JSONArray(widgetData.getString("tasks_json", "[]")) } catch (e: Exception) { JSONArray() }
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_today_tasks)
            val done = widgetData.int("tasks_done")
            val total = widgetData.int("tasks_total")
            v.setTextViewText(R.id.tasks_count, "$done/$total")
            v.setProgressBar(R.id.tasks_progress, if (total == 0) 1 else total, done, false)
            for (i in rows.indices) {
                if (i < tasks.length()) {
                    val t = tasks.getJSONObject(i)
                    val time = t.optString("time")
                    val mark = if (t.optBoolean("done")) "✓  " else if (t.optBoolean("high")) "!  " else "○  "
                    v.setTextViewText(rows[i], mark + (if (time.isNotEmpty()) "$time  " else "") + t.optString("title"))
                    v.setTextColor(rows[i], if (t.optBoolean("done")) 0xFF6B6B73.toInt() else 0xFFF4F4F5.toInt())
                    v.setViewVisibility(rows[i], View.VISIBLE)
                } else {
                    v.setViewVisibility(rows[i], View.GONE)
                }
            }
            v.setViewVisibility(R.id.tasks_empty, if (tasks.length() == 0) View.VISIBLE else View.GONE)
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/tasks"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** 2x2 — next prayer with a live countdown (Chronometer, no polling). Tap → Prayer. */
class NextPrayerWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val at = widgetData.getString("prayer_at_ms", "0")?.toLongOrNull() ?: 0L
        val name = widgetData.getString("prayer_name", "—")
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_next_prayer)
            v.setTextViewText(R.id.prayer_name, name)
            val time = java.text.SimpleDateFormat("HH:mm", java.util.Locale.getDefault()).format(java.util.Date(at))
            v.setTextViewText(R.id.prayer_time, time)
            val remaining = at - System.currentTimeMillis()
            if (remaining > 0) {
                v.setChronometer(R.id.prayer_countdown, SystemClock.elapsedRealtime() + remaining, null, true)
                v.setChronometerCountDown(R.id.prayer_countdown, true)
            }
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/prayer"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** 4x1 — the five prayer times of the day, prayed ones dimmed with a check. */
class PrayerDayWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val names = intArrayOf(R.id.p0_name, R.id.p1_name, R.id.p2_name, R.id.p3_name, R.id.p4_name)
        val times = intArrayOf(R.id.p0_time, R.id.p1_time, R.id.p2_time, R.id.p3_time, R.id.p4_time)
        val arr = try { JSONArray(widgetData.getString("prayer_times_json", "[]")) } catch (e: Exception) { JSONArray() }
        val next = widgetData.getString("prayer_name", "")
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_prayer_day)
            for (i in 0 until 5) {
                if (i < arr.length()) {
                    val p = arr.getJSONObject(i)
                    val n = p.optString("name")
                    v.setTextViewText(names[i], if (p.optBoolean("done")) "✓ $n" else n)
                    v.setTextViewText(times[i], p.optString("time"))
                    val color = when {
                        n == next -> 0xFFF7B43C.toInt()
                        p.optBoolean("done") -> 0xFF6B6B73.toInt()
                        else -> 0xFFF4F4F5.toInt()
                    }
                    v.setTextColor(times[i], color)
                }
            }
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/prayer"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** 2x2 — day ring: habits + tasks + streak. Tap → Overview. */
class DayRingWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val hd = widgetData.int("habits_done"); val ht = widgetData.int("habits_total")
        val td = widgetData.int("tasks_done"); val tt = widgetData.int("tasks_total")
        val total = ht + tt; val done = hd + td
        val pct = if (total == 0) 0 else done * 100 / total
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_day_ring)
            v.setProgressBar(R.id.ring, 100, pct, false)
            v.setTextViewText(R.id.ring_pct, "$pct%")
            v.setTextViewText(R.id.ring_habits, "Habits $hd/$ht")
            v.setTextViewText(R.id.ring_tasks, "Tasks $td/$tt")
            v.setTextViewText(R.id.ring_streak, "🔥 ${widgetData.int("streak")}")
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/overview"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** 4x1 — budget left + spent today, with quick "+ Expense" and one-tap sleep toggle. */
class BudgetWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val cur = widgetData.getString("currency", "DT")
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_budget)
            v.setTextViewText(R.id.budget_left, "${widgetData.getString("left_month", "0")} $cur")
            v.setTextViewText(R.id.budget_today, "Today ${widgetData.getString("spent_today", "0")} $cur")
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/budget"))
            v.setOnClickPendingIntent(R.id.budget_add, open(context, "open/budget"))
            v.setOnClickPendingIntent(R.id.sleep_toggle, open(context, "action/sleep"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
