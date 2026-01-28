package com.batterymonitor.battery_guardian

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.SharedPreferences
import android.os.BatteryManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import java.util.*

/**
 * Servicio nativo que monitorea la batería cuando se conecta el cargador
 * Se ejecuta independientemente de Flutter
 */
class BatteryMonitoringService : Service() {
    
    companion object {
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_MONITOR = "battery_monitoring_channel"
        private const val CHANNEL_ALARM = "battery_alarm_channel"
        private const val TAG = "BatteryMonitorService"
        
        fun startService(context: Context) {
            val intent = Intent(context, BatteryMonitoringService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun stopService(context: Context) {
            val intent = Intent(context, BatteryMonitoringService::class.java)
            context.stopService(intent)
        }
    }
    
    private var isMonitoring = false
    private var lastLevel = -1
    
    override fun onCreate() {
        super.onCreate()
        Log.i(TAG, "Servicio creado")
        createNotificationChannel()
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "Servicio iniciado")
        
        val notification = createNotification("Monitoreando batería", "Esperando carga completa...")
        startForeground(NOTIFICATION_ID, notification)
        
        if (!isMonitoring) {
            isMonitoring = true
            startMonitoring()
        }
        
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    override fun onDestroy() {
        super.onDestroy()
        isMonitoring = false
        Log.i(TAG, "Servicio detenido")
    }
    
    private fun getBatteryLevel(): Int {
        return try {
            val batteryStatus = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            val level = batteryStatus?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
            val scale = batteryStatus?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
            if (level >= 0 && scale > 0) {
                (level * 100 / scale.toFloat()).toInt()
            } else {
                -1
            }
        } catch (e: Exception) {
            -1
        }
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val monitorChannel = NotificationChannel(
                CHANNEL_MONITOR,
                "Monitoreo de Batería",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Monitorea el nivel de batería en segundo plano"
                setShowBadge(false)
            }

            val alarmChannel = NotificationChannel(
                CHANNEL_ALARM,
                "Alerta de batería llena",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Alarma cuando la batería llega a 100%"
                setShowBadge(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(monitorChannel)
            manager?.createNotificationChannel(alarmChannel)
        }
    }
    
    private fun createNotification(title: String, text: String): Notification {
        return NotificationCompat.Builder(this, CHANNEL_MONITOR)
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_menu_info_details)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
    }
    
    private fun startMonitoring() {
        Thread {
            while (isMonitoring) {
                try {
                    val batteryStatus = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                    
                    val level = batteryStatus?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
                    val scale = batteryStatus?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
                    val status = batteryStatus?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
                    
                    val batteryPercent = if (level >= 0 && scale > 0) {
                        (level * 100 / scale.toFloat()).toInt()
                    } else {
                        -1
                    }
                    
                    val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                                   status == BatteryManager.BATTERY_STATUS_FULL
                    
                    if (batteryPercent != lastLevel) {
                        lastLevel = batteryPercent
                        Log.i(TAG, "Nivel: $batteryPercent%, Cargando: $isCharging")
                        
                        // Actualizar notificación solo si batería > 90%
                        if (batteryPercent >= 90) {
                            val notification = createNotification(
                                "Batería: $batteryPercent%",
                                if (isCharging) "Cargando..." else "No conectado"
                            )
                            val manager = getSystemService(NotificationManager::class.java)
                            manager?.notify(NOTIFICATION_ID, notification)
                        }
                    }
                    
                    // Si llegó al 100% y está cargando, lanzar alarma
                    if (batteryPercent >= 100 && isCharging) {
                        Log.i(TAG, "¡100% alcanzado! Lanzando alarma")
                        launchAlarmIfFlutterNotActive()
                        // Detener servicio - la app de Flutter tomará el control
                        stopSelf()
                    }
                    
                    // Si se desconectó el cargador, detener servicio
                    if (!isCharging) {
                        Log.i(TAG, "Cargador desconectado, deteniendo servicio")
                        stopSelf()
                    }
                    
                    // Intervalo dinámico - OPTIMIZADO: más largo en batería baja
                    val sleepTime = when {
                        batteryPercent >= 98 -> 5000L   // 5s cuando está cerca del 100%
                        batteryPercent >= 95 -> 10000L  // 10s al 95-97%
                        batteryPercent >= 90 -> 15000L  // 15s al 90-94%
                        else -> 120000L                 // 2 MINUTOS debajo de 90% (MUCHO MÁS EFICIENTE)
                    }
                    Thread.sleep(sleepTime)
                    
                } catch (e: Exception) {
                    Log.e(TAG, "Error en monitoreo", e)
                }
            }
        }.start()
    }
    
    private fun launchAlarmActivity() {
        try {
            val intent = Intent(this, AlarmFullscreenActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            startActivity(intent)
        } catch (e: Exception) {
            Log.e(TAG, "Error lanzando alarm activity", e)
        }
    }
    
    private fun launchAlarmIfFlutterNotActive() {
        try {
            // Guardar flag con timestamp
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit().apply {
                putInt("flutter.battery_full_at", (System.currentTimeMillis() / 1000).toInt())
                putBoolean("flutter.battery_full_handled", false)
                apply()
            }
            
            // Lanzar Full-Screen Intent vía notificación (forma correcta)
            Log.i(TAG, "Batería 100% - Mostrando notificación con Full-Screen Intent")
            showBatteryFullNotification()
        } catch (e: Exception) {
            Log.e(TAG, "Error en launchAlarmIfFlutterNotActive", e)
        }
    }
    
    private fun showBatteryFullNotification() {
        try {
            // Intent para la actividad de alarma
            val fullScreenIntent = Intent(this, AlarmFullscreenActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            val fullScreenPendingIntent = PendingIntent.getActivity(
                this, 0, fullScreenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            // Notificación con Full-Screen Intent
            val notification = NotificationCompat.Builder(this, CHANNEL_ALARM)
                .setContentTitle("¡Batería Completa!")
                .setContentText("Desconecta el cargador ahora")
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(fullScreenPendingIntent, true) // Full-Screen Intent
                .setAutoCancel(true)
                .build()
            
            val manager = getSystemService(NotificationManager::class.java)
            manager?.notify(999, notification)
            
        } catch (e: Exception) {
            Log.e(TAG, "Error mostrando notificación", e)
        }
    }
}
