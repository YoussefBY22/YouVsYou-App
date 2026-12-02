package com.seif.nizam.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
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

/** 2x2 — day ring: habits + tasks + streak. Tap → Habits. */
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
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/habits"))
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

/** 4x2 — active projects with their progress and next step. Tap → Projects. */
class ProjectsWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val names = intArrayOf(R.id.proj_0, R.id.proj_1, R.id.proj_2, R.id.proj_3)
        val bars = intArrayOf(R.id.proj_0_bar, R.id.proj_1_bar, R.id.proj_2_bar, R.id.proj_3_bar)
        val nexts = intArrayOf(R.id.proj_0_next, R.id.proj_1_next, R.id.proj_2_next, R.id.proj_3_next)
        val arr = try { JSONArray(widgetData.getString("projects_json", "[]")) } catch (e: Exception) { JSONArray() }
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.widget_projects)
            for (i in names.indices) {
                if (i < arr.length()) {
                    val p = arr.getJSONObject(i)
                    val pct = p.optInt("pct")
                    v.setTextViewText(names[i], "${p.optString("name")}  ·  $pct%")
                    v.setProgressBar(bars[i], 100, pct, false)
                    val next = p.optString("next")
                    v.setTextViewText(nexts[i], if (next.isEmpty()) "" else "→ $next")
                    v.setViewVisibility(nexts[i], if (next.isEmpty()) View.GONE else View.VISIBLE)
                    v.setViewVisibility(names[i], View.VISIBLE)
                    v.setViewVisibility(bars[i], View.VISIBLE)
                } else {
                    v.setViewVisibility(names[i], View.GONE)
                    v.setViewVisibility(bars[i], View.GONE)
                    v.setViewVisibility(nexts[i], View.GONE)
                }
            }
            v.setViewVisibility(R.id.proj_empty, if (arr.length() == 0) View.VISIBLE else View.GONE)
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "open/projects"))
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
