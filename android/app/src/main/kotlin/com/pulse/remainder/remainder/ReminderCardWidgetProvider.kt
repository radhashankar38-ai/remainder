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
import org.json.JSONObject

class ReminderCardWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_COMPLETE_REMINDER) {
            val reminderId = intent.getStringExtra(EXTRA_REMINDER_ID)
            if (!reminderId.isNullOrBlank()) {
                markCompletedFromWidget(context, reminderId)
            }
            return
        }
        super.onReceive(context, intent)
    }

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
                .remove(keyFor(id, "filter"))
                .remove(keyFor(id, "showNotes"))
                .remove(keyFor(id, "showAction"))
        }
        editor.apply()
    }

    companion object {
        const val PREFS_NAME = "remainder_card_widget"
        const val ACTION_COMPLETE_REMINDER =
            "com.pulse.remainder.remainder.ACTION_COMPLETE_REMINDER"
        const val EXTRA_REMINDER_ID = "reminder_id"

        const val PRESET_AUTO = "auto"
        const val PRESET_1X2 = "1x2"
        const val PRESET_2X1 = "2x1"
        const val PRESET_2X2 = "2x2"
        const val PRESET_2X3 = "2x3"
        const val PRESET_3X2 = "3x2"
        const val PRESET_4X4 = "4x4"

        const val FILTER_ALL = "all"
        const val FILTER_URGENT = "urgent"
        const val FILTER_HIGH = "high"
        const val FILTER_TODAY = "today"

        private const val KEY_CARDS_JSON = "cardsJson"
        private const val KEY_PENDING_DONE = "pendingCompletedIds"

        private fun keyFor(appWidgetId: Int, field: String): String = "rc_${appWidgetId}_$field"

        fun saveConfig(
            context: Context,
            appWidgetId: Int,
            preset: String,
            filter: String,
            showNotes: Boolean,
            showAction: Boolean,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(keyFor(appWidgetId, "preset"), preset)
                .putString(keyFor(appWidgetId, "filter"), filter)
                .putBoolean(keyFor(appWidgetId, "showNotes"), showNotes)
                .putBoolean(keyFor(appWidgetId, "showAction"), showAction)
                .apply()

            renderWidget(context, AppWidgetManager.getInstance(context), appWidgetId)
        }

        fun loadPreset(context: Context, appWidgetId: Int): String =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(keyFor(appWidgetId, "preset"), PRESET_AUTO) ?: PRESET_AUTO

        fun loadFilter(context: Context, appWidgetId: Int): String =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(keyFor(appWidgetId, "filter"), FILTER_ALL) ?: FILTER_ALL

        fun loadShowNotes(context: Context, appWidgetId: Int): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(keyFor(appWidgetId, "showNotes"), true)

        fun loadShowAction(context: Context, appWidgetId: Int): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(keyFor(appWidgetId, "showAction"), true)

        fun saveCardsSnapshot(context: Context, cardsJson: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_CARDS_JSON, cardsJson).apply()
            refreshAll(context)
        }

        fun consumePendingCompletedIds(context: Context): List<String> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val set = prefs.getStringSet(KEY_PENDING_DONE, emptySet())?.toList() ?: emptyList()
            if (set.isNotEmpty()) {
                prefs.edit().remove(KEY_PENDING_DONE).apply()
            }
            return set
        }

        private fun markCompletedFromWidget(context: Context, reminderId: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val pending = prefs.getStringSet(KEY_PENDING_DONE, emptySet())?.toMutableSet()
                ?: mutableSetOf()
            pending.add(reminderId)

            val raw = prefs.getString(KEY_CARDS_JSON, "[]") ?: "[]"
            val updated = JSONArray()
            try {
                val arr = JSONArray(raw)
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    if (obj.optString("id") != reminderId) {
                        updated.put(obj)
                    }
                }
            } catch (_: Exception) {
            }

            prefs.edit()
                .putStringSet(KEY_PENDING_DONE, pending)
                .putString(KEY_CARDS_JSON, updated.toString())
                .apply()

            refreshAll(context)
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ReminderCardWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                renderWidget(context, manager, id)
            }
        }

        private fun resolvePreset(preset: String, options: Bundle?): String {
            if (preset != PRESET_AUTO) return preset
            val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 240) ?: 240
            val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 120) ?: 120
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
            PRESET_1X2 -> R.layout.widget_rcard_1x2
            PRESET_2X1 -> R.layout.widget_rcard_2x1
            PRESET_2X2 -> R.layout.widget_rcard_2x2
            PRESET_2X3 -> R.layout.widget_rcard_2x3
            PRESET_4X4 -> R.layout.widget_rcard_4x4
            else -> R.layout.widget_rcard_3x2
        }

        private data class CardStyle(
            val cardBg: Int,
            val badgeBg: Int,
            val badgeText: Int,
            val badgeLabel: String,
            val fg: Int,
            val muted: Int,
            val trackBg: Int,
            val thumbBg: Int,
            val thumbText: Int,
        )

        private fun styleFor(priority: String, isOverdue: Boolean): CardStyle {
            return when {
                priority == "urgent" || isOverdue -> CardStyle(
                    cardBg = R.drawable.rcard_bg_urgent,
                    badgeBg = R.drawable.rcard_badge_white,
                    badgeText = Color.parseColor("#FFB91C1C"),
                    badgeLabel = if (priority == "urgent") "Urgent" else "Overdue",
                    fg = Color.parseColor("#FFFFFFFF"),
                    muted = Color.parseColor("#E6FFFFFF"),
                    trackBg = R.drawable.rcard_track_urgent,
                    thumbBg = R.drawable.rcard_thumb_white,
                    thumbText = Color.parseColor("#FFB91C1C"),
                )
                priority == "high" -> CardStyle(
                    cardBg = R.drawable.rcard_bg_high,
                    badgeBg = R.drawable.rcard_badge_dark_alpha,
                    badgeText = Color.parseColor("#FF1F1800"),
                    badgeLabel = "High",
                    fg = Color.parseColor("#FF1F1800"),
                    muted = Color.parseColor("#BF1F1800"),
                    trackBg = R.drawable.rcard_track_colored,
                    thumbBg = R.drawable.rcard_thumb_dark,
                    thumbText = Color.parseColor("#FFFACC15"),
                )
                priority == "medium" -> CardStyle(
                    cardBg = R.drawable.rcard_bg_medium,
                    badgeBg = R.drawable.rcard_badge_dark_alpha,
                    badgeText = Color.parseColor("#FF052E16"),
                    badgeLabel = "Medium",
                    fg = Color.parseColor("#FF052E16"),
                    muted = Color.parseColor("#BF052E16"),
                    trackBg = R.drawable.rcard_track_colored,
                    thumbBg = R.drawable.rcard_thumb_dark,
                    thumbText = Color.parseColor("#FF4ADE80"),
                )
                else -> CardStyle(
                    cardBg = R.drawable.rcard_bg_low,
                    badgeBg = R.drawable.rcard_badge_muted,
                    badgeText = Color.parseColor("#FFA3A3A3"),
                    badgeLabel = "Low",
                    fg = Color.parseColor("#FFF5F5F5"),
                    muted = Color.parseColor("#FFA3A3A3"),
                    trackBg = R.drawable.rcard_track_low,
                    thumbBg = R.drawable.rcard_thumb_white,
                    thumbText = Color.parseColor("#FF111111"),
                )
            }
        }

        private fun filterCards(rawJson: String, filter: String): List<JSONObject> {
            val out = mutableListOf<JSONObject>()
            try {
                val arr = JSONArray(rawJson)
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    val priority = obj.optString("priority", "low")
                    val isOverdue = obj.optBoolean("isOverdue", false)
                    val isToday = obj.optBoolean("isToday", false)
                    val include = when (filter) {
                        FILTER_URGENT -> priority == "urgent" || isOverdue
                        FILTER_HIGH -> priority == "urgent" || priority == "high" || isOverdue
                        FILTER_TODAY -> isToday || isOverdue
                        else -> true
                    }
                    if (include) out.add(obj)
                }
            } catch (_: Exception) {
            }
            return out
        }

        private fun launchAppIntent(context: Context, requestCode: Int): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun completeIntent(
            context: Context,
            reminderId: String,
            requestCode: Int,
        ): PendingIntent {
            val intent = Intent(context, ReminderCardWidgetProvider::class.java).apply {
                action = ACTION_COMPLETE_REMINDER
                putExtra(EXTRA_REMINDER_ID, reminderId)
            }
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        fun renderWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            providedOptions: Bundle? = null,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val options = providedOptions ?: appWidgetManager.getAppWidgetOptions(appWidgetId)
            val resolvedPreset = resolvePreset(loadPreset(context, appWidgetId), options)
            val filter = loadFilter(context, appWidgetId)
            val showNotes = loadShowNotes(context, appWidgetId)
            val showAction = loadShowAction(context, appWidgetId)
            val cards = filterCards(prefs.getString(KEY_CARDS_JSON, "[]") ?: "[]", filter)

            val views = RemoteViews(context.packageName, layoutFor(resolvedPreset))
            val openPending = launchAppIntent(context, 9300 + appWidgetId)
            views.setOnClickPendingIntent(R.id.rc_root, openPending)

            if (resolvedPreset == PRESET_4X4) {
                bindStackedDeck(context, views, appWidgetId, cards, showAction, openPending)
            } else {
                bindSingleCard(
                    context,
                    views,
                    appWidgetId,
                    resolvedPreset,
                    cards.firstOrNull(),
                    showNotes,
                    showAction,
                    openPending,
                )
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun bindSingleCard(
            context: Context,
            views: RemoteViews,
            appWidgetId: Int,
            preset: String,
            card: JSONObject?,
            showNotes: Boolean,
            showAction: Boolean,
            openPending: PendingIntent,
        ) {
            if (card == null) {
                val style = styleFor("low", false)
                views.setInt(R.id.rc_card, "setBackgroundResource", style.cardBg)
                views.setTextViewText(R.id.rc_due, "REMAINDER")
                views.setTextColor(R.id.rc_due, style.muted)
                views.setInt(R.id.rc_badge, "setBackgroundResource", style.badgeBg)
                views.setTextViewText(R.id.rc_badge, "Done")
                views.setTextColor(R.id.rc_badge, style.badgeText)
                views.setTextViewText(R.id.rc_title, "All caught up")
                views.setTextColor(R.id.rc_title, style.fg)
                if (preset == PRESET_2X2 || preset == PRESET_2X3 || preset == PRESET_3X2) {
                    views.setViewVisibility(R.id.rc_notes, View.VISIBLE)
                    views.setTextViewText(R.id.rc_notes, "Tap to add a reminder")
                    views.setTextColor(R.id.rc_notes, style.muted)
                }
                views.setViewVisibility(R.id.rc_action, View.GONE)
                views.setOnClickPendingIntent(R.id.rc_card, openPending)
                return
            }

            val id = card.optString("id", "")
            val title = card.optString("title", "Reminder")
            val notes = card.optString("notes", "")
            val due = card.optString("dueHeader", "")
            val priority = card.optString("priority", "low")
            val isOverdue = card.optBoolean("isOverdue", false)
            val style = styleFor(priority, isOverdue)

            views.setInt(R.id.rc_card, "setBackgroundResource", style.cardBg)
            views.setTextViewText(R.id.rc_due, due)
            views.setTextColor(R.id.rc_due, style.muted)
            views.setInt(R.id.rc_badge, "setBackgroundResource", style.badgeBg)
            views.setTextViewText(R.id.rc_badge, style.badgeLabel)
            views.setTextColor(R.id.rc_badge, style.badgeText)
            views.setTextViewText(R.id.rc_title, title)
            views.setTextColor(R.id.rc_title, style.fg)

            if (preset == PRESET_2X2 || preset == PRESET_2X3 || preset == PRESET_3X2) {
                if (showNotes && notes.isNotBlank()) {
                    views.setViewVisibility(R.id.rc_notes, View.VISIBLE)
                    views.setTextViewText(R.id.rc_notes, notes)
                    views.setTextColor(R.id.rc_notes, style.muted)
                } else {
                    views.setViewVisibility(R.id.rc_notes, View.GONE)
                }
            }

            if (showAction && id.isNotBlank()) {
                views.setViewVisibility(R.id.rc_action, View.VISIBLE)
                views.setInt(R.id.rc_action, "setBackgroundResource", style.trackBg)
                views.setInt(R.id.rc_thumb, "setBackgroundResource", style.thumbBg)
                views.setTextColor(R.id.rc_thumb, style.thumbText)
                if (preset != PRESET_2X1) {
                    views.setTextColor(R.id.rc_action_label, style.fg)
                }
                if (preset == PRESET_2X2 || preset == PRESET_2X3 || preset == PRESET_3X2) {
                    views.setTextColor(R.id.rc_chevrons, style.fg)
                }
                views.setOnClickPendingIntent(
                    R.id.rc_action,
                    completeIntent(context, id, 9500 + appWidgetId),
                )
            } else {
                views.setViewVisibility(R.id.rc_action, View.GONE)
            }
            views.setOnClickPendingIntent(R.id.rc_card, openPending)
        }

        private data class DeckSlot(
            val cardId: Int,
            val dueId: Int,
            val badgeId: Int,
            val titleId: Int,
            val actionId: Int,
            val thumbId: Int,
            val labelId: Int,
            val chevronsId: Int,
        )

        private fun bindStackedDeck(
            context: Context,
            views: RemoteViews,
            appWidgetId: Int,
            cards: List<JSONObject>,
            showAction: Boolean,
            openPending: PendingIntent,
        ) {
            val slots = listOf(
                DeckSlot(
                    R.id.rc_c1, R.id.rc_c1_due, R.id.rc_c1_badge, R.id.rc_c1_title,
                    R.id.rc_c1_action, R.id.rc_c1_thumb, R.id.rc_c1_action_label, R.id.rc_c1_chevrons,
                ),
                DeckSlot(
                    R.id.rc_c2, R.id.rc_c2_due, R.id.rc_c2_badge, R.id.rc_c2_title,
                    R.id.rc_c2_action, R.id.rc_c2_thumb, R.id.rc_c2_action_label, R.id.rc_c2_chevrons,
                ),
                DeckSlot(
                    R.id.rc_c3, R.id.rc_c3_due, R.id.rc_c3_badge, R.id.rc_c3_title,
                    R.id.rc_c3_action, R.id.rc_c3_thumb, R.id.rc_c3_action_label, R.id.rc_c3_chevrons,
                ),
            )

            views.setViewVisibility(
                R.id.rc_empty,
                if (cards.isEmpty()) View.VISIBLE else View.GONE,
            )
            views.setOnClickPendingIntent(R.id.rc_empty, openPending)

            for (i in slots.indices) {
                val s = slots[i]
                if (i < cards.size) {
                    val card = cards[i]
                    val id = card.optString("id", "")
                    val title = card.optString("title", "Reminder")
                    val due = card.optString("dueHeader", "")
                    val priority = card.optString("priority", "low")
                    val isOverdue = card.optBoolean("isOverdue", false)
                    val style = styleFor(priority, isOverdue)

                    views.setViewVisibility(s.cardId, View.VISIBLE)
                    views.setInt(s.cardId, "setBackgroundResource", style.cardBg)
                    views.setTextViewText(s.dueId, due)
                    views.setTextColor(s.dueId, style.muted)
                    views.setInt(s.badgeId, "setBackgroundResource", style.badgeBg)
                    views.setTextViewText(s.badgeId, style.badgeLabel)
                    views.setTextColor(s.badgeId, style.badgeText)
                    views.setTextViewText(s.titleId, title)
                    views.setTextColor(s.titleId, style.fg)

                    if (showAction && id.isNotBlank()) {
                        views.setViewVisibility(s.actionId, View.VISIBLE)
                        views.setInt(s.actionId, "setBackgroundResource", style.trackBg)
                        views.setInt(s.thumbId, "setBackgroundResource", style.thumbBg)
                        views.setTextColor(s.thumbId, style.thumbText)
                        views.setTextColor(s.labelId, style.fg)
                        views.setTextColor(s.chevronsId, style.fg)
                        views.setOnClickPendingIntent(
                            s.actionId,
                            completeIntent(context, id, 9700 + appWidgetId * 10 + i),
                        )
                    } else {
                        views.setViewVisibility(s.actionId, View.GONE)
                    }
                    views.setOnClickPendingIntent(s.cardId, openPending)
                } else {
                    views.setViewVisibility(s.cardId, View.GONE)
                }
            }
        }
    }
}
