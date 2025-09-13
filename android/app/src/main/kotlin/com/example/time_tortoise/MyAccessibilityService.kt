package com.example.time_tortoise

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.TextView
import android.widget.Toast
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Timer
import java.util.TimerTask

class MyAccessibilityService : AccessibilityService() {
    private var lastBlockedApp: String? = null
    private var lastOpenedApp: String? = null
    private val trackedAppOpens = mutableSetOf<String>()
    private var scheduleCheckTimer: Timer? = null
    private var updateReceiver: BroadcastReceiver? = null

    private fun getBlockedApps(): Set<String> {
        try {
            // Try to get blocked apps from the location where ScheduleManager saves them
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val blockedAppsJson = prefs.getString("flutter.blocked_apps", "[]")
            
            Log.d("AppBlocking", "Raw JSON from SharedPreferences: $blockedAppsJson")
            
            if (blockedAppsJson != null && blockedAppsJson != "[]") {
                val jsonArray = org.json.JSONArray(blockedAppsJson)
                val blockedApps = mutableSetOf<String>()
                
                Log.d("AppBlocking", "JSON array length: ${jsonArray.length()}")
                
                for (i in 0 until jsonArray.length()) {
                    val packageName = jsonArray.getString(i)
                    blockedApps.add(packageName)
                    Log.d("AppBlocking", "Added blocked app: $packageName")
                }
                
                Log.d("AppBlocking", "Loaded ${blockedApps.size} blocked apps from FlutterSharedPreferences: $blockedApps")
                return blockedApps
            }
            
            // Fallback to the old location
            val fallbackPrefs = getSharedPreferences("focus_prefs", Context.MODE_PRIVATE)
            val fallbackBlockedApps = fallbackPrefs.getStringSet("blocked_apps", emptySet()) ?: emptySet()
            Log.d("AppBlocking", "Loaded blocked apps from fallback location: $fallbackBlockedApps")
            return fallbackBlockedApps
            
        } catch (e: Exception) {
            Log.e("AppBlocking", "Error loading blocked apps: ${e.message}")
            return emptySet()
        }
    }

    private fun trackAppOpen(packageName: String) {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            
            Log.d("AppOpensTracker", "🔵 TRACKING: Starting to track $packageName")
            
            // Check if it's a new day and reset counts if needed
            checkAndResetDailyCounters(prefs)
            
            val key = "flutter.app_opens_$packageName"
            val currentCount = prefs.getInt(key, 0)
            val newCount = currentCount + 1
            prefs.edit().putInt(key, newCount).apply()
            
            Log.d("AppOpensTracker", "🔵 TRACKING: App opened: $packageName ($newCount times today)")
            Log.d("AppOpensTracker", "🔵 TRACKING: Stored key: $key with value: $newCount")
            
            // Verify the value was stored
            val verifyCount = prefs.getInt(key, -999)
            Log.d("AppOpensTracker", "🔵 TRACKING: Verification read: $key = $verifyCount")
        } catch (e: Exception) {
            Log.e("AppOpensTracker", "Error tracking app open: ${e.message}")
            e.printStackTrace()
        }
    }
    
    private fun checkAndResetDailyCounters(prefs: android.content.SharedPreferences) {
        val today = getCurrentDateString()
        val lastResetDate = prefs.getString("flutter.last_reset_date", "")
        
        Log.d("AppOpensTracker", "🟡 RESET CHECK: today=$today, lastReset=$lastResetDate")
        
        if (lastResetDate != today) {
            Log.d("AppOpensTracker", "🟡 RESET: New day detected, performing reset...")
            // It's a new day, reset all app_opens counters
            val editor = prefs.edit()
            
            // Find and remove all app_opens keys
            val keysToRemove = mutableListOf<String>()
            for (key in prefs.all.keys) {
                if (key.startsWith("flutter.app_opens_")) {
                    keysToRemove.add(key)
                    editor.remove(key)
                }
            }
            
            // Update the reset date
            editor.putString("flutter.last_reset_date", today)
            editor.apply()
            
            Log.d("AppOpensTracker", "🟡 RESET: Cleared ${keysToRemove.size} app opens counters for new day: $keysToRemove")
        } else {
            Log.d("AppOpensTracker", "🟡 RESET: Same day, no reset needed")
        }
    }
    
    private fun getCurrentDateString(): String {
        val calendar = java.util.Calendar.getInstance()
        return "${calendar.get(java.util.Calendar.YEAR)}-${(calendar.get(java.util.Calendar.MONTH) + 1).toString().padStart(2, '0')}-${calendar.get(java.util.Calendar.DAY_OF_MONTH).toString().padStart(2, '0')}"
    }
    
    private fun checkMaxOpensLimit(packageName: String) {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val maxOpens = prefs.getInt("flutter.app_max_opens_$packageName", -1)
        
        if (maxOpens > 0) {
            val currentOpens = prefs.getInt("flutter.app_opens_$packageName", 0)
            
            if (currentOpens >= maxOpens) {
                Log.d("AppOpensTracker", "Max opens reached for $packageName: $currentOpens/$maxOpens")
                // For now, just log - later we can show a warning or block
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        
        // Configure accessibility service properly
        val info = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                         AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS or
                    AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
            notificationTimeout = 100
            packageNames = null // Monitor all packages
        }
        serviceInfo = info
        
        Log.d("MyAccessibilityService", "Accessibility service connected and configured")
        
        // Register broadcast receiver for updates
        registerUpdateReceiver()
        
        // Start periodic schedule checking
        startScheduleChecking()
    }

    private fun registerUpdateReceiver() {
        updateReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    "com.example.time_tortoise.UPDATE_BLOCKED_APPS" -> {
                        Log.d("MyAccessibilityService", "Received blocked apps update broadcast")
                        reloadBlockedApps()
                    }
                    "com.example.time_tortoise.CHECK_SCHEDULES" -> {
                        Log.d("MyAccessibilityService", "Received schedule check broadcast")
                        reloadBlockedApps()
                    }
                }
            }
        }
        
        val filter = IntentFilter().apply {
            addAction("com.example.time_tortoise.UPDATE_BLOCKED_APPS")
            addAction("com.example.time_tortoise.CHECK_SCHEDULES")
        }
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(updateReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(updateReceiver, filter)
        }
    }

    private fun unregisterUpdateReceiver() {
        updateReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Exception) {
                Log.e("MyAccessibilityService", "Error unregistering receiver: ${e.message}")
            }
            updateReceiver = null
        }
    }
    
    private fun startScheduleChecking() {
        scheduleCheckTimer?.cancel()
        scheduleCheckTimer = Timer()
        scheduleCheckTimer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                checkSchedulesAndUpdateBlockedApps()
            }
        }, 0, 60000) // Check every minute
    }
    
    private fun checkSchedulesAndUpdateBlockedApps() {
        try {
            // This will be called every minute to check schedules
            Log.d("ScheduleChecker", "Periodic schedule check triggered")
            
            // Force reload blocked apps from SharedPreferences
            reloadBlockedApps()
            
            // Request schedule update from Flutter app via broadcast
            val intent = Intent("com.example.time_tortoise.CHECK_SCHEDULES")
            sendBroadcast(intent)
            
        } catch (e: Exception) {
            Log.e("ScheduleChecker", "Error in schedule check: ${e.message}")
        }
    }

    private fun reloadBlockedApps() {
        try {
            // Force reload blocked apps from SharedPreferences
            val blockedApps = getBlockedApps()
            Log.d("AppBlocking", "Reloaded blocked apps: $blockedApps")
        } catch (e: Exception) {
            Log.e("AppBlocking", "Error reloading blocked apps: ${e.message}")
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        try {
            val packageName = event?.packageName?.toString() ?: return
            
            // Log ALL window state changes to see what's being detected
            if (event?.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                Log.d("MyAccessibilityService", "Window state changed for package: $packageName")
                
                // Filter out system apps and our own app
                if (packageName != "com.example.time_tortoise" && 
                    packageName != "com.android.systemui" &&
                    packageName != "android" &&
                    !packageName.startsWith("com.android.") &&
                    lastOpenedApp != packageName) {
                    
                    lastOpenedApp = packageName
                    Log.d("MyAccessibilityService", "Processing app launch: $packageName")
                    
                    // ALWAYS track app opens first (before any blocking)
                    // This ensures we count attempts even if the app gets blocked
                    trackAppOpen(packageName)
                    
                    // THEN handle blocking (separate logic)
                    handleAppBlocking(packageName)
                } else {
                    Log.d("MyAccessibilityService", "Skipping system app: $packageName")
                }
            }
        } catch (e: Exception) {
            Log.e("MyAccessibilityService", "Error in onAccessibilityEvent: ${e.message}")
        }
    }
    
    private fun handleAppBlocking(packageName: String) {
        try {
            // Check if app is in blocked list (for scheduled focus sessions)
            val blockedApps = getBlockedApps()
            Log.d("AppBlocking", "Checking if $packageName is blocked. Blocked apps: $blockedApps")
            
            if (blockedApps.contains(packageName)) {
                if (lastBlockedApp != packageName) {
                    lastBlockedApp = packageName
                    Log.d("AppBlocking", "BLOCKING app launch: $packageName")
                    launchBlockScreen()
                } else {
                    Log.d("AppBlocking", "Already blocked this app recently: $packageName")
                }
            } else {
                lastBlockedApp = null
                Log.d("AppBlocking", "App $packageName is not blocked")
            }
        } catch (e: Exception) {
            Log.e("AppBlocking", "Error handling app blocking: ${e.message}")
        }
    }

    private fun launchBlockScreen() {
        try {
            Log.d("AppBlocking", "Launching block screen")
            val intent = Intent(this, BlockScreenActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or 
                         Intent.FLAG_ACTIVITY_CLEAR_TOP or
                         Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
        startActivity(intent)
            
            // Removed: returning to Home. Keep the block screen in front.
            // goHome()
            
        } catch (e: Exception) {
            Log.e("AppBlocking", "Error launching block screen: ${e.message}")
        }
    }

    private fun goHome() {
        try {
            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            startActivity(homeIntent)
        } catch (e: Exception) {
            Log.e("AppBlocking", "Error going home: ${e.message}")
        }
    }

    override fun onInterrupt() {}

    override fun onUnbind(intent: Intent?): Boolean {
        // Stop the schedule checking timer
        scheduleCheckTimer?.cancel()
        scheduleCheckTimer = null
        
        // Unregister broadcast receiver
        unregisterUpdateReceiver()
        
        return super.onUnbind(intent)
    }
} 