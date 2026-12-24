package com.pulse.remainder.remainder

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.widget.Switch
import android.widget.TextView

class RemainderWidgetConfigActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var selectedPreset = RemainderWidgetProvider.PRESET_AUTO
    private var selectedTheme = RemainderWidgetProvider.THEME_LIGHT

    private lateinit var sizeChips: Map<String, TextView>
    private lateinit var themeChips: Map<String, TextView>
    private lateinit var subtitleSwitch: Switch
    private lateinit var progressSwitch: Switch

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

        setContentView(R.layout.activity_widget_config)

        selectedPreset = RemainderWidgetProvider.loadPreset(this, appWidgetId)
        selectedTheme = RemainderWidgetProvider.loadTheme(this, appWidgetId)

        sizeChips = mapOf(
            RemainderWidgetProvider.PRESET_AUTO to findViewById(R.id.cfg_size_auto),
            RemainderWidgetProvider.PRESET_1X2 to findViewById(R.id.cfg_size_1x2),
            RemainderWidgetProvider.PRESET_2X1 to findViewById(R.id.cfg_size_2x1),
            RemainderWidgetProvider.PRESET_2X2 to findViewById(R.id.cfg_size_2x2),
            RemainderWidgetProvider.PRESET_2X3 to findViewById(R.id.cfg_size_2x3),
            RemainderWidgetProvider.PRESET_3X2 to findViewById(R.id.cfg_size_3x2),
            RemainderWidgetProvider.PRESET_4X4 to findViewById(R.id.cfg_size_4x4),
        )
        themeChips = mapOf(
            RemainderWidgetProvider.THEME_LIGHT to findViewById(R.id.cfg_theme_light),
            RemainderWidgetProvider.THEME_DARK to findViewById(R.id.cfg_theme_dark),
        )
        subtitleSwitch = findViewById(R.id.cfg_show_subtitle)
        progressSwitch = findViewById(R.id.cfg_show_progress)

        subtitleSwitch.isChecked = RemainderWidgetProvider.loadShowSubtitle(this, appWidgetId)
        progressSwitch.isChecked = RemainderWidgetProvider.loadShowProgress(this, appWidgetId)

        sizeChips.forEach { (preset, view) ->
            view.setOnClickListener {
                selectedPreset = preset
                updateSelectionUi()
            }
        }
        themeChips.forEach { (theme, view) ->
            view.setOnClickListener {
                selectedTheme = theme
                updateSelectionUi()
            }
        }

        findViewById<TextView>(R.id.cfg_save).setOnClickListener {
            RemainderWidgetProvider.saveConfig(
                context = this,
                appWidgetId = appWidgetId,
                preset = selectedPreset,
                theme = selectedTheme,
                showSubtitle = subtitleSwitch.isChecked,
                showProgress = progressSwitch.isChecked,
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
        themeChips.forEach { (theme, view) ->
            applyChipStyle(view, theme == selectedTheme)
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
