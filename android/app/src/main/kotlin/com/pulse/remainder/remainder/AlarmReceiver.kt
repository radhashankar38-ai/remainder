package com.pulse.remainder.remainder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        val title = intent.getStringExtra("title") ?: "REMAINDER"
        val body = intent.getStringExtra("body") ?: "Reminder due now"
        val isAlarm = intent.getBooleanExtra("isAlarm", false)
        val soundEnabled = intent.getBooleanExtra("soundEnabled", true)

        NotificationHelper.showNotification(
            context = context,
            id = id,
            title = title,
            body = body,
            isAlarm = isAlarm,
            playSound = soundEnabled,
        )
    }
}
