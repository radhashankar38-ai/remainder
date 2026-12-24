package com.pulse.remainder.remainder

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.widget.Switch
import android.widget.TextView

class ReminderCardWidgetConfigActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var selectedPreset = ReminderCardWidgetProvider.PRESET_AUTO
    private var selectedFilter = ReminderCardWidgetProvider.FILTER_ALL

    private lateinit var sizeChips: Map<String, TextView>
    private lateinit var filterChips: Map<String, TextView>
    private lateinit var notesSwitch: Switch
    private lateinit var actionSwitch: Switch

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)

        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        setContentView(R.layout.activity_rcard_config)

        selectedPreset = ReminderCardWidgetProvider.loadPreset(this, appWidgetId)
        selectedFilter = ReminderCardWidgetProvider.loadFilter(this, appWidgetId)

        sizeChips = mapOf(
            ReminderCardWidgetProvider.PRESET_AUTO to findViewById(R.id.rc_cfg_size_auto),
            ReminderCardWidgetProvider.PRESET_1X2 to findViewById(R.id.rc_cfg_size_1x2),
            ReminderCardWidgetProvider.PRESET_2X1 to findViewById(R.id.rc_cfg_size_2x1),
            ReminderCardWidgetProvider.PRESET_2X2 to findViewById(R.id.rc_cfg_size_2x2),
            ReminderCardWidgetProvider.PRESET_2X3 to findViewById(R.id.rc_cfg_size_2x3),
            ReminderCardWidgetProvider.PRESET_3X2 to findViewById(R.id.rc_cfg_size_3x2),
            ReminderCardWidgetProvider.PRESET_4X4 to findViewById(R.id.rc_cfg_size_4x4),
        )
        filterChips = mapOf(
            ReminderCardWidgetProvider.FILTER_ALL to findViewById(R.id.rc_cfg_filter_all),
            ReminderCardWidgetProvider.FILTER_URGENT to findViewById(R.id.rc_cfg_filter_urgent),
            ReminderCardWidgetProvider.FILTER_HIGH to findViewById(R.id.rc_cfg_filter_high),
            ReminderCardWidgetProvider.FILTER_TODAY to findViewById(R.id.rc_cfg_filter_today),
        )
        notesSwitch = findViewById(R.id.rc_cfg_show_notes)
        actionSwitch = findViewById(R.id.rc_cfg_show_action)

        notesSwitch.isChecked = ReminderCardWidgetProvider.loadShowNotes(this, appWidgetId)
        actionSwitch.isChecked = ReminderCardWidgetProvider.loadShowAction(this, appWidgetId)

        sizeChips.forEach { (preset, view) ->
            view.setOnClickListener {
                selectedPreset = preset
                updateSelectionUi()
            }
        }
        filterChips.forEach { (filter, view) ->
            view.setOnClickListener {
                selectedFilter = filter
                updateSelectionUi()
            }
        }

        findViewById<TextView>(R.id.rc_cfg_save).setOnClickListener {
            ReminderCardWidgetProvider.saveConfig(
                context = this,
                appWidgetId = appWidgetId,
                preset = selectedPreset,
                filter = selectedFilter,
                showNotes = notesSwitch.isChecked,
                showAction = actionSwitch.isChecked,
            )
            val resultIntent = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            setResult(RESULT_OK, resultIntent)
            finish()
        }

        updateSelectionUi()
    }

    private fun updateSelectionUi() {
        sizeChips.forEach { (preset, view) ->
            applyChipStyle(view, preset == selectedPreset)
        }
        filterChips.forEach { (filter, view) ->
            applyChipStyle(view, filter == selectedFilter)
        }
    }

    private fun applyChipStyle(view: TextView, selected: Boolean) {
        if (selected) {
            view.setBackgroundResource(R.drawable.widget_btn_primary)
            view.setTextColor(Color.parseColor("#FF000000"))
        } else {
            view.setBackgroundResource(R.drawable.widget_btn_chip)
            view.setTextColor(Color.parseColor("#FFF5F5F5"))
        }
    }
}
