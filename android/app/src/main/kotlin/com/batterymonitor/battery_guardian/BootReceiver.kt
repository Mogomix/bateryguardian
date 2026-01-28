package com.batterymonitor.battery_guardian

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * BroadcastReceiver que se activa al arrancar el dispositivo
 * Esto asegura que la app salga del "stopped state" y pueda
 * recibir broadcasts de ACTION_POWER_CONNECTED
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.i("BootReceiver", "Dispositivo iniciado, app lista para monitorear")
            // Solo registrar que la app está activa
            // No hacer nada más para no consumir batería innecesariamente
        }
    }
}
