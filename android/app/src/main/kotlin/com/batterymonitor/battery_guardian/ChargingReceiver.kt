package com.batterymonitor.battery_guardian

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.ComponentName
import android.content.SharedPreferences
import android.util.Log

/**
 * BroadcastReceiver que detecta cuando se conecta el cargador
 * e inicia el servicio nativo de monitoreo
 */
class ChargingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_POWER_CONNECTED) {
            try {
                // Verificar si el usuario ya completó setup
                val prefs: SharedPreferences = context.getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE
                )
                val onboardingSeen = prefs.getBoolean("flutter.onboarding_seen", false)
                val permissionsGranted = prefs.getBoolean("flutter.permissions_granted", false)
                
                if (!onboardingSeen || !permissionsGranted) {
                    Log.i("ChargingReceiver", "Setup no completado, ignorando evento de cargador")
                    return
                }

                // Iniciar servicio nativo de monitoreo
                BatteryMonitoringService.startService(context)
                Log.i("ChargingReceiver", "Servicio de monitoreo nativo iniciado")
                
            } catch (e: Exception) {
                Log.e("ChargingReceiver", "Error en ChargingReceiver", e)
            }
        } else if (intent.action == Intent.ACTION_POWER_DISCONNECTED) {
            // Detener servicio al desconectar
            try {
                BatteryMonitoringService.stopService(context)
                Log.i("ChargingReceiver", "Servicio detenido por desconexión")
            } catch (e: Exception) {
                Log.e("ChargingReceiver", "Error deteniendo servicio", e)
            }
        }
    }
}
