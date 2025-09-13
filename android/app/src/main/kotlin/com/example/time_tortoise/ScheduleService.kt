package com.example.time_tortoise

import android.app.*
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import java.util.*

class ScheduleService : Service() {
    private var timer: Timer? = null
    private val NOTIFICATION_ID = 1001
    private val CHANNEL_ID = "schedule_service_channel"
    
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(NOTIFICATION_ID, createNotification())
        startScheduleChecking()
        return START_STICKY
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Schedule Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps schedule checking active"
            }
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Time Tortoise")
            .setContentText("Monitoring schedules")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
    
    private fun startScheduleChecking() {
        timer?.cancel()
        timer = Timer()
        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                checkSchedules()
            }
        }, 0, 30000) // Check every 30 seconds
    }
    
    private fun checkSchedules() {
        try {
            Log.d("ScheduleService", "Checking schedules...")
            
            // Get current time
            val now = Calendar.getInstance()
            val currentHour = now.get(Calendar.HOUR_OF_DAY)
            val currentMinute = now.get(Calendar.MINUTE)
            val currentDay = now.get(Calendar.DAY_OF_WEEK)
            
            // Get schedules from shared preferences (simplified approach)
            val prefs = getSharedPreferences("schedule_data", Context.MODE_PRIVATE)
            val scheduleCount = prefs.getInt("schedule_count", 0)
            
            val activeBlockedApps = mutableListOf<String>()
            
            for (i in 0 until scheduleCount) {
                val scheduleEnabled = prefs.getBoolean("schedule_${i}_enabled", false)
                if (scheduleEnabled) {
                    val startHour = prefs.getInt("schedule_${i}_start_hour", 0)
                    val startMinute = prefs.getInt("schedule_${i}_start_minute", 0)
                    val endHour = prefs.getInt("schedule_${i}_end_hour", 0)
                    val endMinute = prefs.getInt("schedule_${i}_end_minute", 0)
                    val days = prefs.getStringSet("schedule_${i}_days", setOf()) ?: setOf()
                    
                    val currentDayName = getDayName(currentDay)
                    if (days.contains(currentDayName)) {
                        val isActive = isTimeInRange(currentHour, currentMinute, startHour, startMinute, endHour, endMinute)
                        if (isActive) {
                            val blockedApps = prefs.getStringSet("schedule_${i}_blocked_apps", setOf()) ?: setOf()
                            activeBlockedApps.addAll(blockedApps)
                        }
                    }
                }
            }
            
            // Update blocked apps
            updateBlockedApps(activeBlockedApps)
            
        } catch (e: Exception) {
            Log.e("ScheduleService", "Error checking schedules: ${e.message}")
        }
    }
    
    private fun isTimeInRange(currentHour: Int, currentMinute: Int, startHour: Int, startMinute: Int, endHour: Int, endMinute: Int): Boolean {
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
    
    private fun getDayName(dayOfWeek: Int): String {
        return when (dayOfWeek) {
            Calendar.SUNDAY -> "Sun"
            Calendar.MONDAY -> "Mon"
            Calendar.TUESDAY -> "Tue"
            Calendar.WEDNESDAY -> "Wed"
            Calendar.THURSDAY -> "Thu"
            Calendar.FRIDAY -> "Fri"
            Calendar.SATURDAY -> "Sat"
            else -> ""
        }
    }
    
    private fun updateBlockedApps(blockedApps: List<String>) {
        val prefs = getSharedPreferences("focus_prefs", Context.MODE_PRIVATE)
        with(prefs.edit()) {
            putStringSet("blocked_apps", blockedApps.toSet())
            apply()
        }
        Log.d("ScheduleService", "Updated blocked apps: $blockedApps")
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    override fun onDestroy() {
        super.onDestroy()
        timer?.cancel()
        timer = null
    }
} 