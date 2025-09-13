package com.example.time_tortoise

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.app.usage.UsageStatsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStats
import android.os.Build
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import android.os.Handler
import android.os.Looper

class AppBlockingAccessibilityService : AccessibilityService() {
    private val TAG = "AppBlockingService"
    private lateinit var sharedPrefs: SharedPreferences
    private var blockedApps = mutableSetOf<String>()
    private var lastBlockedTime = 0L
    private var updateReceiver: BroadcastReceiver? = null
    private var lastUpdateTimestamp: Long = 0L
    private var schedulesTimer: java.util.Timer? = null
    private var foregroundTimer: java.util.Timer? = null
    private var lastOpenedApp: String? = null
    private var currentForegroundApp: String? = null
    private var currentForegroundStartMs: Long = 0L
    private var lastAccrualTimestampMs: Long = 0L
    private val channelId = "time_tortoise_alerts"
    private val scheduleChannelId = "time_tortoise_focus_alerts"
    private var lastScheduleActive: Boolean = false
    
    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "Accessibility service connected")
        
        // Initialize shared preferences
        sharedPrefs = getSharedPreferences("app_blocking_prefs", Context.MODE_PRIVATE)
        
        // Load blocked apps from SharedPreferences
        loadBlockedApps()
        
        // Register broadcast receiver for updates
        registerUpdateReceiver()
        
        // Start lightweight schedule polling (every 60s)
        startSchedulesPolling()
        
        // Enable lightweight foreground accumulation to ensure mid-use blocking triggers reliably
        startForegroundAccumulation()
        
        // Configure accessibility service
        val info = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS or AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
            notificationTimeout = 100
        }
        serviceInfo = info

        // Ensure notification channels exist
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val existing = manager.getNotificationChannel(channelId)
                if (existing == null) {
                    val channel = NotificationChannel(
                        channelId,
                        "Time Tortoise Alerts",
                        NotificationManager.IMPORTANCE_DEFAULT
                    )
                    channel.description = "Notifications for approaching app limits"
                    manager.createNotificationChannel(channel)
                }
                // Dedicated channel for schedule start/stop with higher importance
                val scheduleExisting = manager.getNotificationChannel(scheduleChannelId)
                if (scheduleExisting == null) {
                    val scheduleChannel = NotificationChannel(
                        scheduleChannelId,
                        "Focus Alerts",
                        NotificationManager.IMPORTANCE_HIGH
                    )
                    scheduleChannel.description = "Alerts when focus schedules start or end"
                    scheduleChannel.enableVibration(true)
                    scheduleChannel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    manager.createNotificationChannel(scheduleChannel)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Channel creation error: ${e.message}")
        }
        
        Log.d(TAG, "Service configured with ${blockedApps.size} blocked apps")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Always check if the blocked apps timestamp changed, reload if needed
        try {
            val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val ts = flutterPrefs.getLong("flutter.blocked_apps_timestamp", 0L)
            if (ts > lastUpdateTimestamp) {
                Log.d(TAG, "Detected newer blocked apps timestamp ($ts > $lastUpdateTimestamp), reloading...")
                loadBlockedApps()
            }
        } catch (_: Exception) {}
        
        if (event?.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
            event?.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
            event.packageName?.let { pkgObj ->
                val pkg = pkgObj.toString()
                val now = System.currentTimeMillis()

                if (isUserApp(pkg)) {
                    // same app - a NO-OP. The timer will handle accumulation and checking.
                } else {
                    // switched apps
                    val delta = now - currentForegroundStartMs
                    if (currentForegroundApp != null && delta > 0) {
                        addForegroundTime(currentForegroundApp!!, delta)
                    }
                    currentForegroundApp = pkg
                    currentForegroundStartMs = now
                }

                    // On app switch, immediately check if the *new* app should be blocked.
                    // This handles the "block on re-entry" case.
                    if (shouldBlockApp(pkg)) {
                        if (now - lastBlockedTime > 1000) {
                            blockApp(pkg)
                            lastBlockedTime = now
                        }
                    }
                }
            }
        }

    private fun isUserApp(packageName: String): Boolean {
        return packageName != "com.example.time_tortoise" &&
                packageName != "com.android.systemui" &&
                packageName != "android" &&
                !packageName.startsWith("com.android.")
    }

    private fun readIntCompat(prefs: SharedPreferences, key: String, defaultValue: Int = 0): Int {
        return try {
            val anyVal = prefs.all[key]
            when (anyVal) {
                is Int -> anyVal
                is Long -> anyVal.toInt()
                is Number -> anyVal.toInt()
                else -> defaultValue
            }
        } catch (e: Exception) {
            defaultValue
        }
    }

    private fun readLongCompat(prefs: SharedPreferences, key: String, defaultValue: Long = 0L): Long {
        return try {
            val anyVal = prefs.all[key]
            when (anyVal) {
                is Long -> anyVal
                is Int -> anyVal.toLong()
                is Number -> anyVal.toLong()
                else -> defaultValue
            }
        } catch (e: Exception) {
            defaultValue
        }
    }

    private fun readBoolCompat(prefs: SharedPreferences, key: String, defaultValue: Boolean = false): Boolean {
        return try {
            val anyVal = prefs.all[key]
            when (anyVal) {
                is Boolean -> anyVal
                else -> defaultValue
            }
        } catch (e: Exception) {
            defaultValue
        }
    }

    private fun readDoubleCompat(prefs: SharedPreferences, key: String, defaultValue: Double = 0.0): Double {
        return try {
            val anyVal = prefs.all[key]
            when (anyVal) {
                is Double -> anyVal
                is Float -> anyVal.toDouble()
                is Number -> anyVal.toDouble()
                else -> defaultValue
            }
        } catch (e: Exception) {
            defaultValue
        }
    }

    private fun shouldBlockApp(packageName: String): Boolean {
        // Schedule-based blocking
        if (blockedApps.contains(packageName)) return true
        // Instant Focus-based blocking
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val endMs = run {
                // Prefer ms key; fall back to secs key * 1000
                val msPrefixed = readLongCompat(prefs, "flutter.instant_end_time", Long.MIN_VALUE)
                val msUnprefixed = readLongCompat(prefs, "instant_end_time", Long.MIN_VALUE)
                val secPrefixed = readIntCompat(prefs, "flutter.instant_end_time_secs", 0).toLong()
                val secUnprefixed = readIntCompat(prefs, "instant_end_time_secs", 0).toLong()
                when {
                    msPrefixed != Long.MIN_VALUE -> msPrefixed
                    msUnprefixed != Long.MIN_VALUE -> msUnprefixed
                    secPrefixed > 0 -> secPrefixed * 1000L
                    secUnprefixed > 0 -> secUnprefixed * 1000L
                    else -> 0L
                }
            }
            // Quiet instant focus check logs to reduce spam
            if (endMs > System.currentTimeMillis()) {
                val csv = run {
                    val p = prefs.getString("flutter.instant_blocked_apps", null)
                    p ?: (prefs.getString("instant_blocked_apps", "") ?: "")
                }
                if (csv.isNotEmpty()) {
                    val set = csv.split(',').map { it.trim() }.filter { it.isNotEmpty() }.toSet()
                    if (set.contains(packageName)) return true
                }
            }
        } catch (_: Exception) {}
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        // Global enforcement toggle (applies to both max opens and time limits). Default ON
        val enforcementEnabled = run {
            val prefixed = readBoolCompat(prefs, "flutter.enforce_time_limit_blocking", true)
            val unprefixed = readBoolCompat(prefs, "enforce_time_limit_blocking", true)
            if (prefs.all.containsKey("flutter.enforce_time_limit_blocking")) prefixed else unprefixed
        }
        if (!enforcementEnabled) return false

        // Max opens-based blocking
        // Flutter stores ints as Long internally; read compatibly and check both flutter.* and raw keys
        var maxOpens = readIntCompat(prefs, "flutter.app_max_opens_$packageName", 0)
        if (maxOpens == 0) {
            maxOpens = readIntCompat(prefs, "app_max_opens_$packageName", 0)
        }
        if (maxOpens > 0) {
            var opens = readIntCompat(prefs, "flutter.app_opens_$packageName", 0)
            if (opens == 0) {
                opens = readIntCompat(prefs, "app_opens_$packageName", 0)
            }
            if (opens >= maxOpens) return true
        }

        // Time limit-based blocking (per-day minutes)
        var limitMinutes = readIntCompat(prefs, "flutter.app_limit_$packageName", 0)
        if (limitMinutes == 0) {
            limitMinutes = readIntCompat(prefs, "app_limit_$packageName", 0)
        }
        if (limitMinutes > 0) {
            var spentMsLocal = readLongCompat(prefs, "flutter.app_ms_today_$packageName", 0L)
            if (spentMsLocal == 0L) {
                // Fallback to minutes counter written by Flutter UI when initializing/syncing
                val minPrefixed = readIntCompat(prefs, "flutter.app_min_today_$packageName", 0)
                val minRaw = readIntCompat(prefs, "app_min_today_$packageName", 0)
                val minutesToday = if (prefs.all.containsKey("flutter.app_min_today_$packageName")) minPrefixed else minRaw
                if (minutesToday > 0) spentMsLocal = minutesToday.toLong() * 60_000L
            }
            val spentMsUsage = getUsageMsToday(packageName)
            val baseline = kotlin.math.max(spentMsLocal, spentMsUsage)

            // Include current session time if this is the active app
            val projected = if (packageName == currentForegroundApp && currentForegroundStartMs > 0L) {
                val now = System.currentTimeMillis()
                baseline + kotlin.math.max(0L, now - currentForegroundStartMs)
            } else {
                baseline
            }
            
            val limitMs = limitMinutes.toLong() * 60_000L
            
            if (projected >= limitMs) return true
        }
        return false
    }

    private fun trackAppOpen(packageName: String) {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            // Reset daily if needed
            checkAndResetDailyCounters(prefs)

            val key = "flutter.app_opens_$packageName"
            val current = prefs.getInt(key, 0)
            val next = current + 1
            prefs.edit().putInt(key, next).apply()
            Log.d(TAG, "App opened: $packageName ($next times today)")

        } catch (e: Exception) {
            Log.e(TAG, "trackAppOpen error: ${e.message}")
        }
    }

    private fun addForegroundTime(packageName: String, deltaMs: Long) {
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            checkAndResetDailyCounters(prefs)
            val key = "flutter.app_ms_today_$packageName"
            val current = prefs.getLong(key, 0L)
            val next = current + deltaMs
            prefs.edit().putLong(key, next).apply()
            lastAccrualTimestampMs = System.currentTimeMillis()

        } catch (e: Exception) {
            Log.e(TAG, "addForegroundTime error: ${e.message}")
        }
    }

    private fun sendSimpleNotification(title: String, body: String, id: Int) {
        try {
            val builder = NotificationCompat.Builder(this, channelId)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
            NotificationManagerCompat.from(this).notify(id, builder.build())
            Log.d(TAG, "Schedule notification: $title - $body")
        } catch (e: Exception) {
            Log.e(TAG, "Schedule notification error: ${e.message}")
        }
    }

    private fun sendScheduleNotification(title: String, body: String, id: Int) {
        try {
            // Honor the master notification toggle from settings
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val notificationsEnabled = readBoolCompat(prefs, "flutter.notifications_enabled", true)
            if (!notificationsEnabled) {
                Log.d(TAG, "Skipping schedule notification because master toggle is off.")
                return
            }

            // Use schedule channel for heads-up + lockscreen visibility
            val builder = NotificationCompat.Builder(this, scheduleChannelId)
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_ALL) // sound + vibration
                .setAutoCancel(true)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            NotificationManagerCompat.from(this).notify(id, builder.build())
            Log.d(TAG, "Schedule HIGH notification: $title - $body")
        } catch (e: Exception) {
            Log.e(TAG, "Schedule HIGH notification error: ${e.message}")
        }
    }

    private fun checkAndResetDailyCounters(prefs: SharedPreferences) {
        val today = getCurrentDateString()
        val last = prefs.getString("flutter.last_reset_date", "")
        if (last != today) {
            val editor = prefs.edit()
            val keys = prefs.all.keys
            for (k in keys) {
                if (k.startsWith("flutter.app_opens_")) {
                    editor.remove(k)
                }
                if (k.startsWith("flutter.app_ms_today_")) {
                    editor.remove(k)
                }
                if (k.startsWith("flutter.notified_approach_time_") ||
                    k.startsWith("flutter.notified_approach_opens_")) {
                    editor.remove(k)
                }
            }
            editor.putString("flutter.last_reset_date", today)
            editor.apply()
            Log.d(TAG, "Daily counters reset for $today")
        }
    }

    private fun getCurrentDateString(): String {
        val cal = java.util.Calendar.getInstance()
        return "${cal.get(java.util.Calendar.YEAR)}-${(cal.get(java.util.Calendar.MONTH)+1).toString().padStart(2,'0')}-${cal.get(java.util.Calendar.DAY_OF_MONTH).toString().padStart(2,'0')}"
    }

    private fun getUsageMsToday(packageName: String): Long {
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val cal = java.util.Calendar.getInstance()
            cal.set(java.util.Calendar.HOUR_OF_DAY, 0)
            cal.set(java.util.Calendar.MINUTE, 0)
            cal.set(java.util.Calendar.SECOND, 0)
            cal.set(java.util.Calendar.MILLISECOND, 0)
            val start = cal.timeInMillis
            val end = System.currentTimeMillis()
            val stats: List<UsageStats> = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            var total = 0L
            for (s in stats) {
                if (s.packageName == packageName) {
                    total += s.totalTimeInForeground
                }
            }
            total
        } catch (e: Exception) {
            0L
        }
    }

    private fun getGoalExceededApps(): Set<String> {
        return try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            // Honor global enforcement toggle (default ON)
            val enforcementEnabled = run {
                val prefixed = readBoolCompat(prefs, "flutter.enforce_time_limit_blocking", true)
                val unprefixed = readBoolCompat(prefs, "enforce_time_limit_blocking", true)
                if (prefs.all.containsKey("flutter.enforce_time_limit_blocking")) prefixed else unprefixed
            }
            if (!enforcementEnabled) return emptySet()

            val exceeded = mutableSetOf<String>()
            // Look for both flutter.app_limit_* and app_limit_* keys
            for (key in prefs.all.keys) {
                val pkg = when {
                    key.startsWith("flutter.app_limit_") -> key.removePrefix("flutter.app_limit_")
                    key.startsWith("app_limit_") -> key.removePrefix("app_limit_")
                    else -> null
                }
                if (!pkg.isNullOrEmpty()) {
                    var limitMinutes = readIntCompat(prefs, "flutter.app_limit_$pkg", 0)
                    if (limitMinutes == 0) limitMinutes = readIntCompat(prefs, "app_limit_$pkg", 0)
                    if (limitMinutes <= 0) continue

                    var spentMsLocal = readLongCompat(prefs, "flutter.app_ms_today_$pkg", 0L)
                    if (spentMsLocal == 0L) {
                        val minPrefixed = readIntCompat(prefs, "flutter.app_min_today_$pkg", 0)
                        val minRaw = readIntCompat(prefs, "app_min_today_$pkg", 0)
                        val minutesToday = if (prefs.all.containsKey("flutter.app_min_today_$pkg")) minPrefixed else minRaw
                        if (minutesToday > 0) spentMsLocal = minutesToday.toLong() * 60_000L
                    }
                    val spentMsUsage = getUsageMsToday(pkg)
                    val baseline = kotlin.math.max(spentMsLocal, spentMsUsage)
                    
                    // Include current session time if this is the active app
                    val projected = if (pkg == currentForegroundApp && currentForegroundStartMs > 0L) {
                        val now = System.currentTimeMillis()
                        baseline + kotlin.math.max(0L, now - currentForegroundStartMs)
                    } else {
                        baseline
                    }
                    
                    if (projected >= limitMinutes.toLong() * 60_000L) {
                        exceeded.add(pkg)
                    }
                }
            }
            exceeded
        } catch (_: Exception) {
            emptySet()
        }
    }

    private fun getActivePackageNow(): String? {
        return try {
            // Prefer accessibility root package
            val node = rootInActiveWindow
            val pkgFromNode = node?.packageName?.toString()
            if (!pkgFromNode.isNullOrEmpty() && isUserApp(pkgFromNode)) {
                pkgFromNode
            } else {
                // Fallback to usage events for last few seconds
                val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
                val end = System.currentTimeMillis()
                var start = end - 10_000L
                var events = usm.queryEvents(start, end)
                val e = UsageEvents.Event()
                var lastForeground: String? = null
                while (events.hasNextEvent()) {
                    events.getNextEvent(e)
                    if (e.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                        e.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                        lastForeground = e.packageName
                    }
                }
                if (lastForeground.isNullOrEmpty()) {
                    // Expand window to 5 minutes if nothing found
                    start = end - 300_000L
                    events = usm.queryEvents(start, end)
                    while (events.hasNextEvent()) {
                        events.getNextEvent(e)
                        if (e.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                            e.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                            lastForeground = e.packageName
                        }
                    }
                }
                if (!lastForeground.isNullOrEmpty() && isUserApp(lastForeground)) {
                    lastForeground
                } else {
                    // Final fallback: pick the app with most recent lastTimeUsed in the past hour
                    val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, end - 3_600_000L, end)
                    var best: UsageStats? = null
                    for (s in stats) {
                        if (!isUserApp(s.packageName)) continue
                        if (best == null || s.lastTimeUsed > best!!.lastTimeUsed) best = s
                    }
                    val candidate = best?.packageName
                    if (!candidate.isNullOrEmpty()) candidate else null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun blockApp(packageName: String) {
        try {
            // Force exit the foreground app first for stubborn full-screen apps
            performGlobalAction(GLOBAL_ACTION_HOME)
            // Then show our blocking screen
            val intent = Intent(this, BlockScreenActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or 
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("blocked_package", packageName)
            }
            Handler(Looper.getMainLooper()).postDelayed({
            startActivity(intent)
            }, 200)
        } catch (e: Exception) {
            Log.e(TAG, "Error blocking app: ${e.message}")
        }
    }

    private fun maybeBlockCurrentForeground() {
        try {
            val node = rootInActiveWindow
            val pkg = node?.packageName?.toString()
            if (!pkg.isNullOrEmpty()) {
                Log.d(TAG, "Foreground check package: $pkg")
                if (shouldBlockApp(pkg)) {
                    Log.d(TAG, "Foreground app is blocked; launching block screen for $pkg")
                    blockApp(pkg)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error checking current foreground app: ${e.message}")
        }
    }

    private fun loadBlockedApps() {
        try {
            Log.d(TAG, "Loading blocked apps...")
            
            // Try to get blocked apps from the location where ScheduleManager saves them
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val blockedAppsJson = prefs.getString("flutter.blocked_apps", "[]")
            val ts = prefs.getLong("flutter.blocked_apps_timestamp", 0L)
            
            Log.d(TAG, "Raw JSON from SharedPreferences: $blockedAppsJson")
            
            if (blockedAppsJson != null && blockedAppsJson != "[]") {
            val jsonArray = JSONArray(blockedAppsJson)
                blockedApps.clear()
                
                Log.d(TAG, "JSON array length: ${jsonArray.length()}")
                
                for (i in 0 until jsonArray.length()) {
                    val packageName = jsonArray.getString(i)
                    blockedApps.add(packageName)
                    Log.d(TAG, "Added blocked app: $packageName")
                }
                // Merge Instant Focus if present
                val instantEnd = run {
                    val prefixed = prefs.getLong("flutter.instant_end_time", Long.MIN_VALUE)
                    if (prefixed != Long.MIN_VALUE) prefixed else prefs.getLong("instant_end_time", 0L)
                }
                if (instantEnd > System.currentTimeMillis()) {
                    val csv = run {
                        val p = prefs.getString("flutter.instant_blocked_apps", null)
                        p ?: (prefs.getString("instant_blocked_apps", "") ?: "")
                    }
                    if (csv.isNotEmpty()) {
                        csv.split(',').forEach { pkg ->
                            val p = pkg.trim()
                            if (p.isNotEmpty()) {
                                blockedApps.add(p)
                                Log.d(TAG, "InstantFocus merge -> $p")
                            }
                        }
                    }
                    Log.d(TAG, "InstantFocus active; merged total blocked=${blockedApps.size}")
                } else {
                    Log.d(TAG, "InstantFocus not active at load time")
                }
                // If a break is active, clear schedule-based blocks immediately and persist empty set
                val breakEnd = run {
                    val prefixed = prefs.getLong("flutter.break_end_time", Long.MIN_VALUE)
                    if (prefixed != Long.MIN_VALUE) prefixed else prefs.getLong("break_end_time", 0L)
                }
                if (breakEnd > System.currentTimeMillis()) {
                    blockedApps.clear()
                    val nowTs = System.currentTimeMillis()
                    prefs.edit()
                        .putString("flutter.blocked_apps", JSONArray().toString())
                        .putLong("flutter.blocked_apps_timestamp", nowTs)
                        .apply()
                    lastUpdateTimestamp = nowTs
                    Log.d(TAG, "Break active; cleared blocked apps immediately (ts=$lastUpdateTimestamp)")
                    maybeBlockCurrentForeground()
                    return
                }
                lastUpdateTimestamp = ts
                Log.d(TAG, "Loaded ${blockedApps.size} blocked apps from FlutterSharedPreferences: $blockedApps (ts=$lastUpdateTimestamp)")
                // Immediately enforce if current foreground app is blocked
                maybeBlockCurrentForeground()
                return
            }
            
            // Fallback to the old location
            val fallbackPrefs = getSharedPreferences("app_blocking_prefs", Context.MODE_PRIVATE)
            val fallbackBlockedAppsJson = fallbackPrefs.getString("blocked_apps", "[]")
            val jsonArray = JSONArray(fallbackBlockedAppsJson)
            
            blockedApps.clear()
            for (i in 0 until jsonArray.length()) {
                blockedApps.add(jsonArray.getString(i))
            }
            lastUpdateTimestamp = System.currentTimeMillis()
            
            Log.d(TAG, "Loaded ${blockedApps.size} blocked apps from fallback location: $blockedApps (ts=$lastUpdateTimestamp)")
            // Immediately enforce if current foreground app is blocked
            maybeBlockCurrentForeground()
        } catch (e: Exception) {
            Log.e(TAG, "Error loading blocked apps: ${e.message}")
            blockedApps.clear()
        }
    }

    fun updateBlockedApps(newBlockedApps: List<String>) {
        try {
            blockedApps.clear()
            blockedApps.addAll(newBlockedApps)
            
            // Save to the location where ScheduleManager expects it
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val jsonArray = JSONArray(newBlockedApps)
            val now = System.currentTimeMillis()
            prefs.edit()
                .putString("flutter.blocked_apps", jsonArray.toString())
                .putLong("flutter.blocked_apps_timestamp", now)
                .apply()
            lastUpdateTimestamp = now
            
            Log.d(TAG, "Updated blocked apps in FlutterSharedPreferences: $blockedApps (ts=$lastUpdateTimestamp)")
            // Immediately enforce if current foreground app is blocked
            maybeBlockCurrentForeground()
        } catch (e: Exception) {
            Log.e(TAG, "Error updating blocked apps: ${e.message}")
        }
    }

    override fun onInterrupt() {
        Log.d(TAG, "Service interrupted")
    }

    private fun registerUpdateReceiver() {
        updateReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    "com.example.time_tortoise.UPDATE_BLOCKED_APPS" -> {
                        Log.d(TAG, "Received blocked apps update broadcast")
                        loadBlockedApps()
                    }
                    "com.example.time_tortoise.CHECK_SCHEDULES" -> {
                        Log.d(TAG, "Received schedule check broadcast")
                        loadBlockedApps()
                        maybeBlockCurrentForeground()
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
        Log.d(TAG, "Registered broadcast receiver for blocked apps updates")
    }

    private fun unregisterUpdateReceiver() {
        updateReceiver?.let {
            try {
                unregisterReceiver(it)
                Log.d(TAG, "Unregistered broadcast receiver")
            } catch (e: Exception) {
                Log.e(TAG, "Error unregistering receiver: ${e.message}")
            }
            updateReceiver = null
        }
    }

    private fun startSchedulesPolling() {
        schedulesTimer?.cancel()
        schedulesTimer = java.util.Timer()
        schedulesTimer?.scheduleAtFixedRate(object : java.util.TimerTask() {
            override fun run() {
                try {
                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    val json = prefs.getString("flutter.schedules_json", null)
                    // Also check Instant Focus expiration
                    val instantEnd = run {
                        val msPrefixed = readLongCompat(prefs, "flutter.instant_end_time", Long.MIN_VALUE)
                        val msUnprefixed = readLongCompat(prefs, "instant_end_time", Long.MIN_VALUE)
                        val secPrefixed = readIntCompat(prefs, "flutter.instant_end_time_secs", 0).toLong()
                        val secUnprefixed = readIntCompat(prefs, "instant_end_time_secs", 0).toLong()
                        when {
                            msPrefixed != Long.MIN_VALUE -> msPrefixed
                            msUnprefixed != Long.MIN_VALUE -> msUnprefixed
                            secPrefixed > 0 -> secPrefixed * 1000L
                            secUnprefixed > 0 -> secUnprefixed * 1000L
                            else -> 0L
                        }
                    }
                    val instantActive = instantEnd > System.currentTimeMillis()
                    Log.d(TAG, "InstantFocus poll instantEnd=$instantEnd active=$instantActive")
                    if (!json.isNullOrEmpty()) {
                        val arr = org.json.JSONArray(json)
                        val now = java.util.Calendar.getInstance()
                        val currentHour = now.get(java.util.Calendar.HOUR_OF_DAY)
                        val currentMinute = now.get(java.util.Calendar.MINUTE)
                        val dayShort = arrayOf("Sun","Mon","Tue","Wed","Thu","Fri","Sat")[now.get(java.util.Calendar.DAY_OF_WEEK)-1]

                        val active = mutableSetOf<String>()
                        for (i in 0 until arr.length()) {
                            val o = arr.getJSONObject(i)
                            if (!o.optBoolean("isEnabled", false)) continue
                            val days = o.optJSONArray("days") ?: continue
                            var dayMatch = false
                            for (d in 0 until days.length()) if (days.getString(d) == dayShort) { dayMatch = true; break }
                            if (!dayMatch) continue
                            val sh = o.optInt("startHour",0)
                            val sm = o.optInt("startMinute",0)
                            val eh = o.optInt("endHour",0)
                            val em = o.optInt("endMinute",0)
                            val inRange = isTimeInRange(currentHour, currentMinute, sh, sm, eh, em)
                            if (inRange) {
                                val apps = o.optJSONArray("blockedApps")
                                if (apps != null) {
                                    for (j in 0 until apps.length()) active.add(apps.getString(j))
                                }
                            }
                        }
                        // Capture schedule-only active (before Instant Focus merge)
                        val scheduleOnlyActiveCount = active.size
                        var scheduleActiveFlag = scheduleOnlyActiveCount > 0

                        // Merge Instant Focus if active
                        if (instantActive) {
                            val csv = run {
                                val p = prefs.getString("flutter.instant_blocked_apps", null)
                                p ?: (prefs.getString("instant_blocked_apps", "") ?: "")
                            }
                            if (csv.isNotEmpty()) {
                                csv.split(',').forEach { pkg ->
                                    val p = pkg.trim()
                                    if (p.isNotEmpty()) active.add(p)
                                }
                            }
                            Log.d(TAG, "InstantFocus poll merged apps: $active")
                        }
                        // Disable schedule-based blocking during break window
                        val breakEnd = run {
                            val prefixed = readLongCompat(prefs, "flutter.break_end_time", Long.MIN_VALUE)
                            val unprefixed = readLongCompat(prefs, "break_end_time", Long.MIN_VALUE)
                            when {
                                prefixed != Long.MIN_VALUE -> prefixed
                                unprefixed != Long.MIN_VALUE -> unprefixed
                                else -> 0L
                            }
                        }
                        val breakActive = breakEnd > System.currentTimeMillis()
                        if (breakActive) {
                            active.clear()
                            Log.d(TAG, "Break active until ${breakEnd}; clearing schedule-based blocks")
                        }

                        // Merge in goal-based time limit exceeded apps (independent of schedule/break)
                        try {
                            val exceeded = getGoalExceededApps()
                            if (exceeded.isNotEmpty()) {
                                active.addAll(exceeded)
                                Log.d(TAG, "Goal-exceeded apps added to blocked set: $exceeded")
                            }
                        } catch (_: Exception) {}

                        // Determine schedule activation state excluding Instant Focus and honoring Break
                        scheduleActiveFlag = scheduleOnlyActiveCount > 0 && !breakActive

                        // Update if changed
                        val prev = blockedApps.toSet()
                        if (prev != active) {
                            blockedApps.clear(); blockedApps.addAll(active)
                            // Persist to FlutterSharedPreferences for consistency
                            val list = org.json.JSONArray(active.toList())
                            val tsNow = System.currentTimeMillis()
                            prefs.edit()
                                .putString("flutter.blocked_apps", list.toString())
                                .putLong("flutter.blocked_apps_timestamp", tsNow)
                                .apply()
                            lastUpdateTimestamp = tsNow
                            Log.d(TAG, "Schedules polling updated blocked apps: $active (ts=$lastUpdateTimestamp)")
                            // Immediately enforce if current foreground app is blocked
                            maybeBlockCurrentForeground()
                        }
                        // Removed approach notifications polling

                        // Fire start/stop notifications when schedule activation changes
                        if (scheduleActiveFlag != lastScheduleActive) {
                            lastScheduleActive = scheduleActiveFlag
                            
                            // Find the specific schedule that triggered the change to check its notification setting
                            var shouldNotify = false
                            if (scheduleActiveFlag) {
                                val activeSchedule = findActiveSchedule(now, dayShort)
                                if (activeSchedule != null && activeSchedule.optBoolean("notificationsEnabled", true)) {
                                    shouldNotify = true
                                }
                            } else {
                                // On stopping, it's harder to know which one stopped, so we notify if any *were* active with notifications on.
                                // This is a simplification; a more complex state machine would be needed to be perfect.
                                shouldNotify = true 
                            }

                            if (shouldNotify) {
                                if (scheduleActiveFlag) {
                                    sendScheduleNotification(
                                        "Focus schedule started",
                                        "Your scheduled focus session is now active.",
                                        3001
                                    )
                                } else {
                                    sendScheduleNotification(
                                        "Focus schedule ended",
                                        "Your scheduled focus session has ended.",
                                        3002
                                    )
                                }
                            }
                        }
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Schedules polling error: ${e.message}")
                }
            }
        }, 0, 60000)
    }

    private fun findActiveSchedule(now: java.util.Calendar, dayShort: String): org.json.JSONObject? {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val json = prefs.getString("flutter.schedules_json", null)
        if (json.isNullOrEmpty()) return null

        val arr = org.json.JSONArray(json)
        val currentHour = now.get(java.util.Calendar.HOUR_OF_DAY)
        val currentMinute = now.get(java.util.Calendar.MINUTE)

        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            if (!o.optBoolean("isEnabled", false)) continue
            val days = o.optJSONArray("days") ?: continue
            var dayMatch = false
            for (d in 0 until days.length()) if (days.getString(d) == dayShort) { dayMatch = true; break }
            if (!dayMatch) continue
            val sh = o.optInt("startHour",0)
            val sm = o.optInt("startMinute",0)
            val eh = o.optInt("endHour",0)
            val em = o.optInt("endMinute",0)
            if (isTimeInRange(currentHour, currentMinute, sh, sm, eh, em)) {
                return o
            }
        }
        return null
    }

    // Removed approach notifications helper
    
    private fun startForegroundAccumulation() {
        foregroundTimer?.cancel()
        foregroundTimer = java.util.Timer()
        foregroundTimer?.scheduleAtFixedRate(object : java.util.TimerTask() {
            override fun run() {
                try {
                    val now = System.currentTimeMillis()
                    val pkgForCheck = currentForegroundApp
                    
                    if (!pkgForCheck.isNullOrEmpty()) {
                        // This timer is now the SINGLE SOURCE OF TRUTH for time accumulation.
                        // Accumulate time for the current app every second.
                        val sinceLastStart = now - currentForegroundStartMs
                        if (sinceLastStart >= 1000) {
                            addForegroundTime(pkgForCheck, sinceLastStart)
                            currentForegroundStartMs = now
                        }

                        // This timer is also the SINGLE SOURCE OF TRUTH for mid-use blocking.
                        if (shouldBlockApp(pkgForCheck)) {
                            if (now - lastBlockedTime > 2000) { // Increased delay to prevent rapid re-blocking
                                Log.d(TAG, "TIMER is blocking $pkgForCheck for exceeding limit.")
                                blockApp(pkgForCheck)
                                lastBlockedTime = now
                            }
                        }
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Foreground accumulation error: ${e.message}")
                }
            }
        }, 1000, 1000)
    }

    private fun isTimeInRange(currentHour: Int, currentMinute: Int,
                               startHour: Int, startMinute: Int,
                               endHour: Int, endMinute: Int): Boolean {
        val current = currentHour * 60 + currentMinute
        val start = startHour * 60 + startMinute
        val end = endHour * 60 + endMinute
        return if (start <= end) current in start until end else (current >= start || current < end)
    }

    override fun onDestroy() {
        super.onDestroy()
        // Flush any pending foreground time for the current app
        try {
            val now = System.currentTimeMillis()
            if (currentForegroundApp != null && currentForegroundStartMs > 0L) {
                val delta = now - currentForegroundStartMs
                if (delta > 0) addForegroundTime(currentForegroundApp!!, delta)
            }
        } catch (_: Exception) {}
        unregisterUpdateReceiver()
        schedulesTimer?.cancel()
        foregroundTimer?.cancel()
        Log.d(TAG, "Service destroyed")
    }
} 