package com.example.time_tortoise

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.view.Gravity
import android.view.KeyEvent
import android.view.WindowManager
import android.widget.TextView
import android.util.Log

class BlockScreenActivity : Activity() {
    companion object {
        private const val TAG = "BlockScreenActivity"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        Log.d(TAG, "BlockScreenActivity created")
        
        val textView = TextView(this)
        textView.text = "🚫 Focus Mode Active!\n\nThis app is blocked during your focus session.\n\nStay focused and productive! 💪"
        textView.textSize = 20f
        textView.setTextColor(0xFFFFFFFF.toInt())
        textView.setBackgroundColor(0xCCFF6B35.toInt())
        textView.gravity = Gravity.CENTER
        textView.setPadding(40, 40, 40, 40)
        setContentView(textView)

        // Make the activity fullscreen and prevent dismissal
        window.addFlags(
            WindowManager.LayoutParams.FLAG_FULLSCREEN or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
        )
        
        // Ensure the activity captures input (do not set NOT_FOCUSABLE)
    }

    override fun onBackPressed() {
        // Prevent back button from dismissing the block screen
        Log.d(TAG, "Back button pressed - ignoring")
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        Log.d(TAG, "Key pressed: $keyCode - ignoring")
        return true
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent?): Boolean {
        Log.d(TAG, "Key released: $keyCode - ignoring")
        return true
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        Log.d(TAG, "New intent received - staying on block screen")
    }
} 