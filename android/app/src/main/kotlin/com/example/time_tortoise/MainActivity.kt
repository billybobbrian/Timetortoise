package com.example.time_tortoise

import android.accessibilityservice.AccessibilityServiceInfo
import android.Manifest
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import android.net.Uri
import android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.provider.Settings
import android.util.Log
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import androidx.core.app.NotificationCompat
import android.app.NotificationChannel
import android.app.NotificationManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.ByteArrayOutputStream

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.time_tortoise/usage_stats"
    private val TAG = "MainActivity"
    private lateinit var sharedPrefs: SharedPreferences

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        sharedPrefs = getSharedPreferences("app_blocking_prefs", Context.MODE_PRIVATE)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateBlockedApps" -> {
                    val blockedApps = call.argument<List<String>>("blockedApps") ?: emptyList()
                    val timestamp = call.argument<Long>("timestamp") ?: System.currentTimeMillis()
                    updateBlockedApps(blockedApps, timestamp, result)
                }
                "isAccessibilityServiceEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    openAccessibilitySettings()
                    result.success(true)
                }
                "restartAccessibilityService" -> {
                    restartAccessibilityService(result)
                }
                "openUsageAccessSettings" -> {
                    openUsageAccessSettings()
                    result.success(true)
                }
                "getAppIconBytes" -> {
                    val packageName = call.argument<String>("packageName")
                    try {
                        val bytes = getAppIconBytes(packageName)
                        if (bytes != null) {
                            result.success(bytes)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "Error getting app icon: ${e.message}")
                        result.success(null)
                    }
                }
                "getAppOpens" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName.isNullOrEmpty()) {
                        result.success(0)
                    } else {
                        try {
                            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                            fun readIntCompat(key: String): Int {
                                return try {
                                    val anyVal = prefs.all[key]
                                    when (anyVal) {
                                        is Int -> anyVal
                                        is Long -> anyVal.toInt()
                                        is Number -> anyVal.toInt()
                                        else -> 0
                                    }
                                } catch (_: Exception) {
                                    0
                                }
                            }
                            var opens = readIntCompat("flutter.app_opens_$packageName")
                            if (opens == 0) {
                                opens = readIntCompat("app_opens_$packageName")
                            }
                            result.success(opens)
                        } catch (e: Exception) {
                            Log.e(TAG, "getAppOpens error for $packageName: ${e.message}")
                            result.success(0)
                        }
                    }
                }
                "notifyCheckSchedules" -> {
                    try {
                        val intent = Intent("com.example.time_tortoise.CHECK_SCHEDULES")
                        sendBroadcast(intent)
                        Log.d(TAG, "Sent CHECK_SCHEDULES broadcast")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Error sending CHECK_SCHEDULES: ${e.message}")
                        result.success(false)
                    }
                }
                "areNotificationsEnabled" -> {
                    try {
                        val enabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
                        result.success(enabled)
                    } catch (e: Exception) {
                        Log.e(TAG, "areNotificationsEnabled error: ${e.message}")
                        result.success(false)
                    }
                }
                "requestPostNotificationsPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        try {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                1001
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "requestPostNotificationsPermission error: ${e.message}")
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }
                "openAppNotificationSettings" -> {
                    try {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            }
                        } else {
                            Intent(ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                            }
                        }
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "openAppNotificationSettings error: ${e.message}")
                        result.success(false)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private val ALERTS_CHANNEL_ID = "time_tortoise_alerts"
    private fun createAlertsChannelIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val existing = manager.getNotificationChannel(ALERTS_CHANNEL_ID)
                if (existing == null) {
                    val channel = NotificationChannel(
                        ALERTS_CHANNEL_ID,
                        "Time Tortoise Alerts",
                        NotificationManager.IMPORTANCE_DEFAULT
                    )
                    channel.description = "Notifications for schedules and goals"
                    manager.createNotificationChannel(channel)
                }
            } catch (_: Exception) {}
        }
    }

    private fun getAppIconBytes(packageName: String?): ByteArray? {
        if (packageName.isNullOrEmpty()) return null
        return try {
            val drawable = packageManager.getApplicationIcon(packageName)
            val bitmap = drawableToBitmap(drawable)
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        } catch (e: Exception) {
            Log.e(TAG, "getAppIconBytes error for $packageName: ${e.message}")
            null
        }
    }

    private fun drawableToBitmap(drawable: Drawable): Bitmap {
        return when (drawable) {
            is BitmapDrawable -> drawable.bitmap
            is AdaptiveIconDrawable -> {
                val width = drawable.intrinsicWidth.coerceAtLeast(1)
                val height = drawable.intrinsicHeight.coerceAtLeast(1)
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bitmap
            }
            else -> {
                val width = drawable.intrinsicWidth.coerceAtLeast(1)
                val height = drawable.intrinsicHeight.coerceAtLeast(1)
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bitmap
            }
        }
    }

    private fun updateBlockedApps(blockedApps: List<String>, timestamp: Long, result: MethodChannel.Result) {
        try {
            Log.d(TAG, "Updating blocked apps: $blockedApps")
            Log.d(TAG, "Blocked apps count: ${blockedApps.size}")
            
            // Save blocked apps to the location where ScheduleManager expects it
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val jsonArray = JSONArray(blockedApps)
            val jsonString = jsonArray.toString()
            
            Log.d(TAG, "JSON string being saved: $jsonString")
            
            prefs.edit()
                .putString("flutter.blocked_apps", jsonString)
                .putLong("flutter.blocked_apps_timestamp", timestamp)
                .apply()
            
            // Verify what was actually saved
            val savedJson = prefs.getString("flutter.blocked_apps", "[]")
            Log.d(TAG, "Verification - saved JSON: $savedJson")
            
            // Send broadcast to notify accessibility service immediately
            val intent = Intent("com.example.time_tortoise.UPDATE_BLOCKED_APPS")
            sendBroadcast(intent)
            Log.d(TAG, "Sent blocked apps update broadcast")
            
            Log.d(TAG, "Successfully updated blocked apps in FlutterSharedPreferences")
            result.success(true)
            
        } catch (e: Exception) {
            Log.e(TAG, "Error updating blocked apps: ${e.message}")
            result.success(false)
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val accessibilityManager = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        val enabledServices = accessibilityManager.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
        
        val serviceName = "$packageName/${AppBlockingAccessibilityService::class.java.name}"
        
        for (service in enabledServices) {
            val serviceId = service.resolveInfo.serviceInfo.let { "${it.packageName}/${it.name}" }
            if (serviceId == serviceName) {
                Log.d(TAG, "Accessibility service is enabled")
                return true
            }
        }
        
        Log.d(TAG, "Accessibility service is not enabled")
        return false
    }

    private fun openAccessibilitySettings() {
        try {
            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            startActivity(intent)
            Log.d(TAG, "Opened accessibility settings")
        } catch (e: Exception) {
            Log.e(TAG, "Error opening accessibility settings: ${e.message}")
        }
    }

    private fun restartAccessibilityService(result: MethodChannel.Result) {
        try {
            // Clear the blocked apps temporarily
            sharedPrefs.edit()
                .remove("blocked_apps")
                .apply()
            
            Log.d(TAG, "Accessibility service restart requested")
            result.success(true)
            
        } catch (e: Exception) {
            Log.e(TAG, "Error restarting accessibility service: ${e.message}")
            result.success(false)
        }
    }

    private fun openUsageAccessSettings() {
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            startActivity(intent)
            Log.d(TAG, "Opened usage access settings")
        } catch (e: Exception) {
            Log.e(TAG, "Error opening usage access settings: ${e.message}")
        }
    }
}
