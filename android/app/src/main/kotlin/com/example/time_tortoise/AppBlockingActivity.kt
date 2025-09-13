package com.example.time_tortoise

import android.app.Activity
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageView
import android.widget.TextView
import android.util.Log

class AppBlockingActivity : Activity() {
    private val TAG = "AppBlockingActivity"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Make this activity appear over other apps
        window.setFlags(
            WindowManager.LayoutParams.FLAG_FULLSCREEN or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            
            WindowManager.LayoutParams.FLAG_FULLSCREEN or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )

        setContentView(R.layout.activity_app_blocking)
        
        val blockedPackage = intent.getStringExtra("blocked_package") ?: "Unknown App"
        Log.d(TAG, "Blocking screen shown for: $blockedPackage")
        
        setupBlockingScreen(blockedPackage)
    }

    private fun setupBlockingScreen(packageName: String) {
        try {
            // Get app info
            val pm = packageManager
            val appInfo = pm.getApplicationInfo(packageName, 0)
            val appName = pm.getApplicationLabel(appInfo).toString()
            val appIcon = pm.getApplicationIcon(appInfo)

            // Setup UI elements
            findViewById<ImageView>(R.id.blocked_app_icon)?.setImageDrawable(appIcon)
            findViewById<TextView>(R.id.blocked_app_name)?.text = appName
            findViewById<TextView>(R.id.blocking_message)?.text = 
                "This app is blocked during your focus session.\nCome back when your schedule ends!"

            // Setup close button
            findViewById<Button>(R.id.close_button)?.setOnClickListener {
                finish()
            }

            // Setup schedule info button
            findViewById<Button>(R.id.view_schedule_button)?.setOnClickListener {
                // Open your main app to view schedules
                val intent = packageManager.getLaunchIntentForPackage("com.example.time_tortoise")
                intent?.let { 
                    startActivity(it)
                    finish()
                }
            }

        } catch (e: Exception) {
            Log.e(TAG, "Error setting up blocking screen: ${e.message}")
            // Fallback UI
            findViewById<TextView>(R.id.blocked_app_name)?.text = "Blocked App"
            findViewById<TextView>(R.id.blocking_message)?.text = 
                "This app is currently blocked by your focus schedule."
        }
    }

    override fun onBackPressed() {
        // Disable back button to prevent bypassing the block
        // Optionally show a message
        findViewById<TextView>(R.id.blocking_message)?.text = 
            "App blocked during focus session.\nUse the close button to return to home."
    }

    override fun onPause() {
        super.onPause()
        // Close the blocking screen when user navigates away
        finish()
    }
} 