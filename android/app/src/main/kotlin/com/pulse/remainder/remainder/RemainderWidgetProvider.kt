package com.pulse.remainder.remainder

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

class RemainderWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            renderWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        renderWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val editor = prefs.edit()
        for (id in appWidgetIds) {
            editor
                .remove(keyFor(id, "preset"))
                .remove(keyFor(id, "theme"))
                .remove(keyFor(id, "showSubtitle"))
                .remove(keyFor(id, "showProgress"))
        }
        editor.apply()
    }

    companion object {
        const val PREFS_NAME = "remainder_bento_widget"

        const val PRESET_AUTO = "auto"
        const val PRESET_1X2 = "1x2"
        const val PRESET_2X1 = "2x1"
        const val PRESET_2X2 = "2x2"
        const val PRESET_2X3 = "2x3"
        const val PRESET_3X2 = "3x2"
        const val PRESET_4X4 = "4x4"

        const val THEME_LIGHT = "light"
        const val THEME_DARK = "dark"

        private fun keyFor(appWidgetId: Int, field: String): String = "w_${appWidgetId}_$field"

        fun saveConfig(
            context: Context,
            appWidgetId: Int,
            preset: String,
            theme: String,
            showSubtitle: Boolean,
            showProgress: Boolean,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(keyFor(appWidgetId, "preset"), preset)
                .putString(keyFor(appWidgetId, "theme"), theme)
                .putBoolean(keyFor(appWidgetId, "showSubtitle"), showSubtitle)
                .putBoolean(keyFor(appWidgetId, "showProgress"), showProgress)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            renderWidget(context, manager, appWidgetId)
        }

        fun loadPreset(context: Context, appWidgetId: Int): String =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(keyFor(appWidgetId, "preset"), PRESET_AUTO) ?: PRESET_AUTO

        fun loadTheme(context: Context, appWidgetId: Int): String =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(keyFor(appWidgetId, "theme"), THEME_LIGHT) ?: THEME_LIGHT

        fun loadShowSubtitle(context: Context, appWidgetId: Int): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(keyFor(appWidgetId, "showSubtitle"), true)

        fun loadShowProgress(context: Context, appWidgetId: Int): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(keyFor(appWidgetId, "showProgress"), true)

        fun saveSnapshot(
            context: Context,
            totalReminders: Int,
            todayActive: Int,
            todayDone: Int,
            todayTotal: Int,
            overdueCount: Int,
            upcomingCount: Int,
            headline: String,
            subtitle: String,
            progressPercent: Int,
            previewJson: String,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putInt("totalReminders", totalReminders)
                .putInt("todayActive", todayActive)
                .putInt("todayDone", todayDone)
                .putInt("todayTotal", todayTotal)
                .putInt("overdueCount", overdueCount)
                .putInt("upcomingCount", upcomingCount)
                .putString("headline", headline)
                .putString("subtitle", subtitle)
                .putInt("progressPercent", progressPercent)
                .putString("previewJson", previewJson)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, RemainderWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                renderWidget(context, manager, id)
            }
        }

        private fun resolvePreset(preset: String, options: Bundle?): String {
            if (preset != PRESET_AUTO) return preset
            val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 240) ?: 240
            val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 140) ?: 140

            // Map launcher dp dimensions cleanly to the 6 supported layouts.
            return when {
                minW < 120 && minH >= 110 -> PRESET_1X2
                minH < 105 && minW >= 110 -> PRESET_2X1
                minW >= 250 && minH >= 240 -> PRESET_4X4
                minW >= 210 && minH < 240 -> PRESET_3X2
                minW < 210 && minH >= 210 -> PRESET_2X3
                else -> PRESET_2X2
            }
        }

        private fun layoutFor(preset: String): Int = when (preset) {
            PRESET_1X2 -> R.layout.widget_bento_1x2
            PRESET_2X1 -> R.layout.widget_bento_2x1
            PRESET_2X2 -> R.layout.widget_bento_2x2
            PRESET_2X3 -> R.layout.widget_bento_2x3
            PRESET_4X4 -> R.layout.widget_bento_4x4
            else -> R.layout.widget_bento_3x2
        }

        fun renderWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            providedOptions: Bundle? = null,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val options = providedOptions ?: appWidgetManager.getAppWidgetOptions(appWidgetId)
            val configuredPreset = loadPreset(context, appWidgetId)
            val resolvedPreset = resolvePreset(configuredPreset, options)
            val isDark = loadTheme(context, appWidgetId) == THEME_DARK
            val showSubtitle = loadShowSubtitle(context, appWidgetId)
            val showProgress = loadShowProgress(context, appWidgetId)

            val todayActive = prefs.getInt("todayActive", 0)
            val todayDone = prefs.getInt("todayDone", 0)
            val todayTotal = prefs.getInt("todayTotal", 0)
            val overdueCount = prefs.getInt("overdueCount", 0)
            val upcomingCount = prefs.getInt("upcomingCount", 0)
            val headline = prefs.getString("headline", "All caught up") ?: "All caught up"
            val subtitle = prefs.getString("subtitle", "Nothing else due today")
                ?: "Nothing else due today"
            val progress = prefs.getInt("progressPercent", 0).coerceIn(0, 100)
            val previewJson = prefs.getString("previewJson", "[]") ?: "[]"

            val views = RemoteViews(context.packageName, layoutFor(resolvedPreset))

            val heroBg = if (isDark) {
                R.drawable.widget_card_hero_dark
            } else {
                R.drawable.widget_card_hero_light
            }
            val tileBg = if (isDark) {
                R.drawable.widget_card_tile_dark
            } else {
                R.drawable.widget_card_tile_light
            }

            val primaryText = if (isDark) Color.parseColor("#FFFFFFFF") else Color.parseColor("#FF000000")
            val mutedText = if (isDark) Color.parseColor("#FFA3A3A3") else Color.parseColor("#FF525252")
            val errorAccent = if (isDark) Color.parseColor("#FFFF7B72") else Color.parseColor("#FFB91C1C")
            val hasOverdue = overdueCount > 0

            // Apply theme backgrounds safely
            views.setInt(R.id.w_focus_card, "setBackgroundResource", heroBg)
            views.setInt(R.id.w_overdue_card, "setBackgroundResource", tileBg)

            views.setTextViewText(R.id.w_focus_count, todayActive.toString().padStart(2, '0'))
            views.setTextColor(R.id.w_focus_count, primaryText)
            views.setTextColor(R.id.w_focus_label, mutedText)

            views.setTextViewText(R.id.w_overdue_count, overdueCount.toString().padStart(2, '0'))
            views.setTextColor(R.id.w_overdue_label, if (hasOverdue) errorAccent else mutedText)
            views.setTextColor(R.id.w_overdue_count, if (hasOverdue) errorAccent else primaryText)

            views.setProgressBar(R.id.w_progress, 100, progress, false)
            views.setProgressBar(R.id.w_progress_dark, 100, progress, false)
            views.setViewVisibility(
                R.id.w_progress,
                if (showProgress && !isDark) View.VISIBLE else View.GONE,
            )
            views.setViewVisibility(
                R.id.w_progress_dark,
                if (showProgress && isDark) View.VISIBLE else View.GONE,
            )

            // Fields present in 2x1, 2x2, 2x3, 3x2, 4x4 (not in 1x2)
            if (resolvedPreset != PRESET_1X2) {
                views.setInt(R.id.w_upcoming_card, "setBackgroundResource", tileBg)
                views.setTextViewText(R.id.w_upcoming_count, upcomingCount.toString().padStart(2, '0'))
                views.setTextColor(R.id.w_upcoming_label, mutedText)
                views.setTextColor(R.id.w_upcoming_count, primaryText)

                views.setTextViewText(R.id.w_headline, headline)
                views.setTextColor(R.id.w_headline, primaryText)
            }

            // Done ratio present in 2x2, 2x3, 3x2, 4x4
            if (resolvedPreset == PRESET_2X2 ||
                resolvedPreset == PRESET_2X3 ||
                resolvedPreset == PRESET_3X2 ||
                resolvedPreset == PRESET_4X4
            ) {
                val ratioText = if (resolvedPreset == PRESET_2X2) {
                    "$todayDone / $todayTotal"
                } else {
                    "$todayDone / $todayTotal Done"
                }
                views.setTextViewText(R.id.w_done_ratio, ratioText)
                views.setTextColor(R.id.w_done_ratio, mutedText)
            }

            // Subtitle present in 2x3, 3x2, 4x4
            if (resolvedPreset == PRESET_2X3 ||
                resolvedPreset == PRESET_3X2 ||
                resolvedPreset == PRESET_4X4
            ) {
                views.setTextViewText(R.id.w_subtitle, subtitle)
                views.setTextColor(R.id.w_subtitle, mutedText)
                views.setViewVisibility(
                    R.id.w_subtitle,
                    if (showSubtitle && subtitle.isNotBlank()) View.VISIBLE else View.GONE,
                )
            }

            // Upcoming preview list present in 4x4
            if (resolvedPreset == PRESET_4X4) {
                views.setInt(R.id.w_list_card, "setBackgroundResource", tileBg)
                views.setTextColor(R.id.w_list_label, mutedText)
                val rowIds = listOf(
                    Triple(R.id.w_row_1, R.id.w_row_1_title, R.id.w_row_1_due),
                    Triple(R.id.w_row_2, R.id.w_row_2_title, R.id.w_row_2_due),
                    Triple(R.id.w_row_3, R.id.w_row_3_title, R.id.w_row_3_due),
                )
                val items = try {
                    JSONArray(previewJson)
                } catch (_: Exception) {
                    JSONArray()
                }
                for (i in rowIds.indices) {
                    val (rowId, titleId, dueId) = rowIds[i]
                    if (i < items.length()) {
                        val obj = items.getJSONObject(i)
                        val title = obj.optString("title", "")
                        val due = obj.optString("due", "")
                        val priority = obj.optString("priority", "low")
                        val isOverdue = obj.optBoolean("isOverdue", false)

                        views.setViewVisibility(rowId, View.VISIBLE)
                        views.setTextViewText(titleId, title)
                        views.setTextViewText(dueId, due)
                        val titleColor = when {
                            priority == "urgent" || isOverdue -> errorAccent
                            priority == "high" -> if (isDark) Color.parseColor("#FFFACC15") else Color.parseColor("#FF92400E")
                            priority == "medium" -> if (isDark) Color.parseColor("#FF4ADE80") else Color.parseColor("#FF15803D")
                            else -> primaryText
                        }
                        views.setTextColor(titleId, titleColor)
                        views.setTextColor(dueId, mutedText)
                    } else {
                        views.setViewVisibility(rowId, View.GONE)
                    }
                }
                views.setTextColor(R.id.w_empty_hint, mutedText)
                views.setViewVisibility(
                    R.id.w_empty_hint,
                    if (items.length() == 0) View.VISIBLE else View.GONE,
                )
            }

            // Launch app on tap
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                9100 + appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.w_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
