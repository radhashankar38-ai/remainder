package com.pulse.remainder.remainder

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val iconChannelName = "com.pulse.remainder.remainder/dynamic_icon"
    private val notifChannelName = "com.pulse.remainder.remainder/notifications"
    private val widgetChannelName = "com.pulse.remainder.remainder/home_widget"

    private val aliasMap = mapOf(
        "none" to "com.pulse.remainder.remainder.MainActivityNone",
        "partial" to "com.pulse.remainder.remainder.MainActivityPartial",
        "done" to "com.pulse.remainder.remainder.MainActivityDone",
    )

    // Defer launcher alias changes until the app moves to the background.
    // Toggling an active <activity-alias> in the foreground causes Android
    // to kill/recreate the app process on many devices/ROMs even with DONT_KILL_APP.
    private var pendingIconKey: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationHelper.ensureChannels(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        RemainderWidgetProvider.saveSnapshot(
                            context = this,
                            totalReminders = call.argument<Int>("totalReminders") ?: 0,
                            todayActive = call.argument<Int>("todayActive") ?: 0,
                            todayDone = call.argument<Int>("todayDone") ?: 0,
                            todayTotal = call.argument<Int>("todayTotal") ?: 0,
                            overdueCount = call.argument<Int>("overdueCount") ?: 0,
                            upcomingCount = call.argument<Int>("upcomingCount") ?: 0,
                            headline = call.argument<String>("headline") ?: "All caught up",
                            subtitle = call.argument<String>("subtitle") ?: "Nothing else due today",
                            progressPercent = call.argument<Int>("progressPercent") ?: 0,
                            previewJson = call.argument<String>("previewJson") ?: "[]",
                        )
                        ReminderCardWidgetProvider.saveCardsSnapshot(
                            context = this,
                            cardsJson = call.argument<String>("cardsJson") ?: "[]",
                        )
                        result.success(true)
                    }
                    "consumePendingCompletions" -> {
                        result.success(ReminderCardWidgetProvider.consumePendingCompletedIds(this))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, iconChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "setIcon") {
                    val iconKey = call.argument<String>("icon") ?: "none"
                    if (aliasMap.containsKey(iconKey)) {
                        pendingIconKey = iconKey
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notifChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermissions" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    4101,
                                )
                            }
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                            !NotificationHelper.canScheduleExactAlarms(this)
                        ) {
                            try {
                                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                            } catch (_: Exception) {
                            }
                        }
                        result.success(NotificationHelper.canScheduleExactAlarms(this))
                    }
                    "checkExactAlarmPermission" -> {
                        result.success(NotificationHelper.canScheduleExactAlarms(this))
                    }
                    "scheduleReminder" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val triggerAt = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
                        val title = call.argument<String>("title") ?: "REMAINDER"
                        val body = call.argument<String>("body") ?: ""
                        val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                        val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                        NotificationHelper.scheduleAlarm(
                            this,
                            id,
                            triggerAt,
                            title,
                            body,
                            isAlarm,
                            soundEnabled,
                        )
                        result.success(true)
                    }
                    "cancelReminder" -> {
                        val id = call.argument<Int>("id") ?: 0
                        NotificationHelper.cancelAlarm(this, id)
                        result.success(true)
                    }
                    "showNotification" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val title = call.argument<String>("title") ?: "REMAINDER"
                        val body = call.argument<String>("body") ?: ""
                        val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                        val playSound = call.argument<Boolean>("playSound") ?: true
                        NotificationHelper.showNotification(
                            this,
                            id,
                            title,
                            body,
                            isAlarm,
                            playSound,
                        )
                        result.success(true)
                    }
                    "playChime" -> {
                        NotificationHelper.playChime(this)
                        result.success(true)
                    }
                    "startAlarmAudio" -> {
                        NotificationHelper.startAlarmAudio(this)
                        result.success(true)
                    }
                    "stopAlarmAudio" -> {
                        NotificationHelper.stopAlarmAudio(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun switchIcon(targetKey: String): Boolean {
        val targetClass = aliasMap[targetKey] ?: return false
        val pm = packageManager
        val pkg = packageName

        // Enable the target alias first so there is always an active launcher entry.
        val targetComponent = ComponentName(pkg, targetClass)
        if (pm.getComponentEnabledSetting(targetComponent) !=
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        ) {
            pm.setComponentEnabledSetting(
                targetComponent,
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                PackageManager.DONT_KILL_APP,
            )
        }

        // Disable all other aliases afterwards.
        for ((_, className) in aliasMap) {
            if (className == targetClass) continue
            val component = ComponentName(pkg, className)
            if (pm.getComponentEnabledSetting(component) !=
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            ) {
                pm.setComponentEnabledSetting(
                    component,
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP,
                )
            }
        }
        return true
    }

    override fun onStop() {
        val key = pendingIconKey
        if (key != null) {
            pendingIconKey = null
            switchIcon(key)
        }
        super.onStop()
    }

    override fun onDestroy() {
        NotificationHelper.stopAlarmAudio(this)
        super.onDestroy()
    }
}
