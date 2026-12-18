package com.atherpulse.solasflow

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * Home-screen Timer Presets widget — concise Lumen-styled quick start.
 *
 * Eight frequently used study presets (1, 5, 10, 15, 20, 25, 30, 45 min)
 * replace the old 15-button grid. Tapping a preset starts that countdown in
 * the app without pushing the fullscreen focus route; only the header opens
 * the app normally. The widget follows the app's light/dark Lumen palette and
 * highlights the active timer preset when one is running or paused.
 */
class TimerPresetsWidget : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateTimerPresetsWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private val PRESET_VIEWS = listOf(
            R.id.btn_1m to 1,
            R.id.btn_5m to 5,
            R.id.btn_10m to 10,
            R.id.btn_15m to 15,
            R.id.btn_20m to 20,
            R.id.btn_25m to 25,
            R.id.btn_30m to 30,
            R.id.btn_45m to 45,
        )

        fun updateAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(
                ComponentName(context, TimerPresetsWidget::class.java)
            )
            for (id in ids) updateTimerPresetsWidget(context, mgr, id)
        }

        fun updateTimerPresetsWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val views = RemoteViews(context.packageName, R.layout.widget_timer_presets)
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val dark = readAppDarkTheme(prefs)
            val ink = color(
                context,
                if (dark) R.color.widget_lumen_ink_dark
                else R.color.widget_lumen_ink
            )
            val inkSoft = color(
                context,
                if (dark) R.color.widget_lumen_ink_soft_dark
                else R.color.widget_lumen_ink_soft
            )
            val accent = color(
                context,
                if (dark) R.color.widget_lumen_accent_dark
                else R.color.widget_lumen_brand
            )
            val backgroundRes = if (dark) {
                R.drawable.widget_presets_bg_dark
            } else {
                R.drawable.widget_presets_bg
            }
            val buttonRes = if (dark) {
                R.drawable.widget_preset_button_bg_dark
            } else {
                R.drawable.widget_preset_button_bg
            }

            views.setInt(R.id.widget_presets_root, "setBackgroundResource", backgroundRes)
            views.setTextColor(R.id.widget_presets_brand, ink)
            views.setTextColor(R.id.widget_presets_status, inkSoft)

            // Tapping the header/brand opens the app normally.
            views.setOnClickPendingIntent(
                R.id.widget_presets_header,
                makeActionIntent(context, "open_app", appWidgetId)
            )

            val active = activePreset(prefs)
            for ((viewId, minutes) in PRESET_VIEWS) {
                views.setOnClickPendingIntent(
                    viewId,
                    makeActionIntent(context, "start_${minutes}m", appWidgetId)
                )
                val isActive = active?.first == minutes
                views.setInt(
                    viewId,
                    "setBackgroundResource",
                    if (isActive) R.drawable.widget_preset_button_active_bg else buttonRes
                )
                views.setTextColor(
                    viewId,
                    if (isActive) {
                        color(context, R.color.widget_lumen_brand_on)
                    } else {
                        ink
                    }
                )
            }

            if (active != null) {
                val (minutes, status) = active
                val label = if (status == "paused") {
                    context.getString(R.string.widget_presets_paused, minutes)
                } else {
                    context.getString(R.string.widget_presets_running, minutes)
                }
                views.setTextViewText(R.id.widget_presets_status, label)
                views.setTextColor(R.id.widget_presets_status, accent)
            } else {
                views.setTextViewText(
                    R.id.widget_presets_status,
                    context.getString(R.string.widget_presets_subtitle)
                )
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun readAppDarkTheme(prefs: SharedPreferences): Boolean {
            val raw = prefs.getString("flutter.SettingsSnapshotV9", null) ?: return false
            return try {
                JSONObject(raw).optBoolean("appDarkTheme", false)
            } catch (_: Exception) {
                false
            }
        }

        private fun activePreset(prefs: SharedPreferences): Pair<Int, String>? {
            val raw = prefs.getString("flutter.TimerRuntimeV1", null) ?: return null
            return try {
                val json = JSONObject(raw)
                val status = json.optString("status", "idle")
                if (status != "running" && status != "paused") return null
                val duration = json.optInt("durationSeconds", 0)
                if (duration <= 0 || duration % 60 != 0) return null
                val minutes = duration / 60
                if (PRESET_VIEWS.none { it.second == minutes }) return null
                minutes to status
            } catch (_: Exception) {
                null
            }
        }

        private fun color(context: Context, resId: Int): Int = context.getColor(resId)

        private fun makeActionIntent(
            context: Context,
            action: String,
            widgetId: Int
        ): PendingIntent {
            val intent = Intent(context, WidgetActionReceiver::class.java).apply {
                putExtra("widget_action", action)
            }
            return PendingIntent.getBroadcast(
                context,
                (action.hashCode() and 0xFFFF) or (widgetId shl 16),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
