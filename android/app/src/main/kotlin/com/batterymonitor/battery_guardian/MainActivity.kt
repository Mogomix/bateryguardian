package com.batterymonitor.battery_guardian

import android.content.Intent
import android.os.Bundle
import android.content.Context
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import android.media.Ringtone
import android.media.RingtoneManager
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private val CHANNEL = "battery_guardian/alarm"
	private val OPTIMIZATION_CHANNEL = "battery_guardian/optimization"
	private val RINGTONE_CHANNEL = "battery_guardian/ringtone"
	private val CHARGER_CHANNEL = "battery_guardian/charger"
	private val BATTERY_STATS_CHANNEL = "battery_guardian/battery_stats"
	private var currentRingtone: Ringtone? = null
	private var chargerChannel: MethodChannel? = null
	private var pendingChargerLaunch = false

	private fun handleChargerIntent(intent: Intent?) {
		val fromCharger = intent?.getBooleanExtra("from_charger", false) == true
		if (fromCharger) {
			Log.i("MainActivity", "App iniciada por conexión de cargador")
			if (chargerChannel != null) {
				try {
					chargerChannel?.invokeMethod("charger_connected", null)
					Log.i("MainActivity", "Evento charger_connected enviado a Flutter")
				} catch (e: Exception) {
					Log.e("MainActivity", "Error enviando evento charger_connected", e)
				}
			} else {
				// Aún no está listo el canal, marcar pendiente
				pendingChargerLaunch = true
				Log.i("MainActivity", "Canal no listo, evento pendiente")
			}
		}
	}

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		// Canal existente alarma
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
			when (call.method) {
				"launchAlarmActivity" -> {
					try {
						val intent = Intent(this, AlarmFullscreenActivity::class.java)
						intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
						startActivity(intent)
						result.success(true)
					} catch (e: Exception) {
						result.error("ACTIVITY_ERROR", e.message, null)
					}
				}
				else -> result.notImplemented()
			}
		}

		// Nuevo canal para optimización de batería
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OPTIMIZATION_CHANNEL).setMethodCallHandler { call, result ->
			when (call.method) {
				"isIgnoringBatteryOptimizations" -> {
					try {
						val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
						val ignoring = pm.isIgnoringBatteryOptimizations(packageName)
						result.success(ignoring)
					} catch (e: Exception) {
						result.error("OPT_CHECK_ERROR", e.message, null)
					}
				}
				"requestIgnoreBatteryOptimizations" -> {
					try {
						val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
						intent.data = Uri.parse("package:$packageName")
						intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
						startActivity(intent)
						result.success(true)
					} catch (e: Exception) {
						result.error("OPT_REQUEST_ERROR", e.message, null)
					}
				}
				"openBatteryOptimizationSettings" -> {
					try {
						val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
						intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
						startActivity(intent)
						result.success(true)
					} catch (e: Exception) {
						result.error("OPT_SETTINGS_ERROR", e.message, null)
					}
				}
				else -> result.notImplemented()
			}
		}

		// Canal para reproducción de ringtones del sistema
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONE_CHANNEL).setMethodCallHandler { call, result ->
			when (call.method) {
				"playRingtone" -> {
					try {
						val uriString = call.argument<String>("uri")
						if (uriString != null) {
							val uri = Uri.parse(uriString)
							currentRingtone?.stop()
							currentRingtone = RingtoneManager.getRingtone(applicationContext, uri)
							currentRingtone?.play()
							result.success(true)
						} else {
							// Sin URI: usar ringtone de alarma por defecto
							val defaultUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
							currentRingtone?.stop()
							currentRingtone = RingtoneManager.getRingtone(applicationContext, defaultUri)
							currentRingtone?.play()
							result.success(true)
						}
					} catch (e: Exception) {
						result.error("RINGTONE_ERROR", e.message, null)
					}
				}
				"stopRingtone" -> {
					try {
						currentRingtone?.stop()
						result.success(true)
					} catch (e: Exception) {
						result.error("RINGTONE_STOP_ERROR", e.message, null)
					}
				}
				"getRingerMode" -> {
					try {
						val audioManager = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
						val ringerMode = audioManager.ringerMode
						// 0 = RINGER_MODE_SILENT, 1 = RINGER_MODE_VIBRATE, 2 = RINGER_MODE_NORMAL
						result.success(ringerMode)
					} catch (e: Exception) {
						result.error("RINGER_MODE_ERROR", e.message, null)
					}
				}
				else -> result.notImplemented()
			}
		}

		// Canal para evento de cargador conectado
		chargerChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHARGER_CHANNEL)
		if (pendingChargerLaunch) {
			pendingChargerLaunch = false
			handleChargerIntent(intent)
		}

		// Nuevo canal para abrir configuración de batería
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BATTERY_STATS_CHANNEL).setMethodCallHandler { call, result ->
			when (call.method) {
				"openBatteryUsageSettings" -> {
					try {
						val intent = Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS)
						intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
						startActivity(intent)
						result.success(true)
					} catch (e: Exception) {
						// Si falla, intentar otra pantalla
						try {
							val intent2 = Intent("android.intent.action.POWER_USAGE_SUMMARY")
							intent2.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
							startActivity(intent2)
							result.success(true)
						} catch (e2: Exception) {
							result.error("BATTERY_SETTINGS_ERROR", e2.message, null)
						}
					}
				}
				else -> result.notImplemented()
			}
		}
	}

	override fun onCreate(savedInstanceState: Bundle?) {
		super.onCreate(savedInstanceState)
		handleChargerIntent(intent)
	}

	override fun onNewIntent(intent: Intent) {
		super.onNewIntent(intent)
		handleChargerIntent(intent)
	}

	override fun onDestroy() {
		currentRingtone?.stop()
		super.onDestroy()
	}
}
