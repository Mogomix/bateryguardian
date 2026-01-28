package com.batterymonitor.battery_guardian

import android.app.Activity
import android.os.Bundle
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class AlarmFullscreenActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        )

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(64, 120, 64, 64)
            setBackgroundColor(0xFF10131A.toInt())
        }

        val title = TextView(this).apply {
            text = "🔋 Batería al 100%"
            textSize = 24f
            setTextColor(0xFFFFFFFF.toInt())
        }

        val message = TextView(this).apply {
            text = "Desconecta el cargador para cuidar la batería"
            textSize = 16f
            setTextColor(0xFFCCCCCC.toInt())
        }

        val dismiss = Button(this).apply {
            text = "Cerrar"
            setOnClickListener { finish() }
        }

        root.addView(title)
        root.addView(message)
        root.addView(dismiss)
        setContentView(root)
    }
}