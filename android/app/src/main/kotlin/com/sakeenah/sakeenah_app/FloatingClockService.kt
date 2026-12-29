package com.sakeenah.sakeenah_app

import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

class FloatingClockService : Service() {
    private var windowManager: WindowManager? = null
    private var floatingView: View? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val city = intent?.getStringExtra("city") ?: "القاهرة"
        val nextPrayer = intent?.getStringExtra("nextPrayer") ?: "الفجر"
        val nextTime = intent?.getStringExtra("nextTime") ?: ""

        if (floatingView == null) {
            createFloatingView(city, nextPrayer, nextTime)
        }
        return START_NOT_STICKY
    }

    private fun createFloatingView(city: String, nextPrayer: String, nextTime: String) {
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(28, 18, 28, 18)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#EE0F5C4D"))
                cornerRadius = 32f
                setStroke(2, Color.parseColor("#DFB464"))
            }
        }

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val title = TextView(this).apply {
            text = "☽ $city"
            setTextColor(Color.parseColor("#DFB464"))
            textSize = 12f
        }

        val closeBtn = TextView(this).apply {
            text = "  ✕"
            setTextColor(Color.WHITE)
            textSize = 14f
            setOnClickListener { stopSelf() }
        }

        header.addView(title)
        header.addView(closeBtn)

        val prayerTv = TextView(this).apply {
            text = "الصلاة القادمة: $nextPrayer ($nextTime)"
            setTextColor(Color.WHITE)
            textSize = 13f
        }

        container.addView(header)
        container.addView(prayerTv)

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = 40
            y = 180
        }

        container.setOnTouchListener(object : View.OnTouchListener {
            private var initialX = 0
            private var initialY = 0
            private var initialTouchX = 0f
            private var initialTouchY = 0f

            override fun onTouch(v: View?, event: MotionEvent): Boolean {
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        initialX = params.x
                        initialY = params.y
                        initialTouchX = event.rawX
                        initialTouchY = event.rawY
                        return true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        params.x = initialX + (event.rawX - initialTouchX).toInt()
                        params.y = initialY + (event.rawY - initialTouchY).toInt()
                        windowManager?.updateViewLayout(container, params)
                        return true
                    }
                }
                return false
            }
        })

        floatingView = container
        windowManager?.addView(container, params)
    }

    override fun onDestroy() {
        super.onDestroy()
        floatingView?.let { windowManager?.removeView(it) }
        floatingView = null
    }
}
