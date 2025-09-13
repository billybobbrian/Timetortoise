package com.example.time_tortoise

import android.app.*
import android.content.Context
import android.content.Intent
import android.os.IBinder
import androidx.core.app.NotificationCompat
import java.util.*
import kotlin.collections.ArrayList

class ScheduleMonitoringService : Service() {
    private var timer: Timer? = null
    private var schedules: List<Map<String, Any>>? = null
    
    companion object {
        const val CHANNEL_ID = "schedule_monitoring"
        const val NOTIFICATION_ID = 1001
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        schedules = intent?.getSerializableExtra("schedules") as? List<Map<String, Any>>
        
        android.util.Log.d("ScheduleService", "Service started with ${schedules?.size ?: 0} schedules")
        
        val notification = createNotification()
        startForeground(NOTIFICATION_ID, notification)
        
        startScheduleMonitoring()
        
        return START_STICKY // Restart if killed
    }

    private fun startScheduleMonitoring() {
        timer?.cancel()
        timer = Timer()
        
        // Check every 30 seconds for schedule changes
        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                checkAndUpdateSchedules()
            }
        }, 0, 30000) // 30 seconds
    }

    private fun checkAndUpdateSchedules() {
        val currentTime = Calendar.getInstance()
        val currentHour = currentTime.get(Calendar.HOUR_OF_DAY)
        val currentMinute = currentTime.get(Calendar.MINUTE)
        val currentDay = getCurrentDayShort()
        
        val activeBlockedApps = mutableListOf<String>()
        
        android.util.Log.d("ScheduleService", "Checking schedules at $currentHour:$currentMinute on $currentDay")
        android.util.Log.d("ScheduleService", "Total schedules: ${schedules?.size ?: 0}")
        
        schedules?.forEach { schedule ->
            val isEnabled = schedule["isEnabled"] as? Boolean ?: false
            val days = schedule["days"] as? List<String> ?: emptyList()
            val startHour = schedule["startHour"] as? Int ?: 0
            val startMinute = schedule["startMinute"] as? Int ?: 0
            val endHour = schedule["endHour"] as? Int ?: 0
            val endMinute = schedule["endMinute"] as? Int ?: 0
            val blockedApps = schedule["blockedApps"] as? List<String> ?: emptyList()
            
            android.util.Log.d("ScheduleService", "Schedule: ${schedule["name"]}, enabled: $isEnabled, days: $days, time: $startHour:$startMinute-$endHour:$endMinute, blocked: $blockedApps")
            
            if (isEnabled && days.contains(currentDay)) {
                if (isTimeInRange(currentHour, currentMinute, startHour, startMinute, endHour, endMinute)) {
                    activeBlockedApps.addAll(blockedApps)
                    android.util.Log.d("ScheduleService", "Schedule is ACTIVE, adding blocked apps: $blockedApps")
                }
            }
        }
        
        android.util.Log.d("ScheduleService", "Final active blocked apps: $activeBlockedApps")
        
        // Update blocked apps
        updateBlockedAppsInService(activeBlockedApps.distinct())
    }

    private fun updateBlockedAppsInService(blockedApps: List<String>) {
        val prefs = getSharedPreferences("app_blocker", Context.MODE_PRIVATE)
        prefs.edit()
            .putStringSet("blocked_apps", blockedApps.toSet())
            .apply()
        
        // Notify AccessibilityService
        val intent = Intent("com.example.time_tortoise.UPDATE_BLOCKED_APPS")
        intent.putStringArrayListExtra("blocked_apps", ArrayList(blockedApps))
        sendBroadcast(intent)
    }

    private fun isTimeInRange(currentHour: Int, currentMinute: Int, 
                             startHour: Int, startMinute: Int, 
                             endHour: Int, endMinute: Int): Boolean {
        val currentMinutes = currentHour * 60 + currentMinute
        val startMinutes = startHour * 60 + startMinute
        val endMinutes = endHour * 60 + endMinute
        
        return if (startMinutes <= endMinutes) {
            currentMinutes >= startMinutes && currentMinutes < endMinutes
        } else {
            // Overnight schedule
            currentMinutes >= startMinutes || currentMinutes < endMinutes
        }
    }

    private fun getCurrentDayShort(): String {
        return when (Calendar.getInstance().get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> "Mon"
            Calendar.TUESDAY -> "Tue"
            Calendar.WEDNESDAY -> "Wed"
            Calendar.THURSDAY -> "Thu"
            Calendar.FRIDAY -> "Fri"
            Calendar.SATURDAY -> "Sat"
            Calendar.SUNDAY -> "Sun"
            else -> ""
        }
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Schedule Monitoring",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Monitors scheduled app blocking"
            setShowBadge(false)
        }
        
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.createNotificationChannel(channel)
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Schedule Monitor Active")
            .setContentText("Monitoring app blocking schedules")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setOngoing(true)
            .build()
    }

    override fun onDestroy() {
        super.onDestroy()
        timer?.cancel()
    }

    override fun onBind(intent: Intent?): IBinder? = null
} 