import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/notification_sound.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'alarm_service.dart';
import 'package:meta/meta.dart';

/// Servicio centralizado para gestionar todas las notificaciones de la app
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  FlutterLocalNotificationsPlugin? _notifications;
  AudioPlayer? _audioPlayer; // Lazy para modo test
  bool _testMode = false;
  bool _batteryFullActive = false;

  /// Inicializa el servicio de notificaciones
  /// Debe llamarse al inicio de la app
  Future<void> initialize({bool testMode = false}) async {
    _testMode = testMode;
    if (_testMode) {
      // No inicializar plugins reales en test
      return;
    }
    // Configuración para Android
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Configuración para iOS (opcional, por si se porta a iOS)
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    _notifications = FlutterLocalNotificationsPlugin();
    await _notifications!.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) async {
        final actionId = response.actionId;
        if (actionId == 'dismiss_alarm') {
          AlarmService().stopAlarm();
          cancelBatteryFull();
        } else if (actionId == 'snooze_5m') {
          AlarmService().snoozeAlarm(5);
          cancelBatteryFull();
        }
      },
    );

    // Solicitar permisos en Android 13+ y iOS
    await requestPermissions();
    _audioPlayer = AudioPlayer();
  }

  /// Solicita permisos necesarios para notificaciones (público para ser llamado desde UI)
  Future<bool> requestPermissions() async {
    if (_testMode) return true;
    try {
      // Android 13+
      final androidPlugin = _notifications
          ?.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidGranted = await androidPlugin
          ?.requestNotificationsPermission();

      // iOS
      final iosPlugin = _notifications
          ?.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final iosGranted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      return androidGranted ?? iosGranted ?? true;
    } catch (e) {
      // Ignorar errores de plataforma (p. ej., en emuladores o versiones antiguas)
      return true;
    }
  }

  /// Muestra notificación de batería cargada con sonido y mensaje personalizados
  Future<void> showBatteryFullNotification(
    NotificationSound sound, {
    String? customMessage,
  }) async {
    if (_batteryFullActive) return; // evitar duplicados
    if (_testMode) return; // Omitir en test
    // Crear canal único por sonido para que Android 8+ permita cambios
    final channelId = 'battery_full_${sound.id}';
    final channelName = 'Batería Completa - ${sound.name}';

    // Configurar sonido según el tipo
    AndroidNotificationSound? androidSound;
    if (sound.type == SoundType.asset && sound.assetPath != null) {
      // Para assets, necesitamos el nombre del archivo sin extensión en res/raw
      final fileName = sound.assetPath!.split('/').last.split('.').first;
      androidSound = RawResourceAndroidNotificationSound(fileName);
    }
    // Si es system (default), androidSound queda null y usa el sonido del sistema

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Notificación cuando la batería alcanza el 100%',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: androidSound,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true, // intentar mostrar pantalla completa (alarma)
      visibility: NotificationVisibility.public,
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'dismiss_alarm',
          'Desactivar',
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'snooze_5m',
          'Snooze 5m',
          cancelNotification: true,
        ),
      ],
      styleInformation: BigTextStyleInformation(
        customMessage ??
            'Tu dispositivo está completamente cargado. Desconectar el cargador ayuda a prolongar la vida útil de la batería.',
      ),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications?.show(
      0, // ID de notificación
      '🔋 Batería al 100%',
      customMessage ?? '¡Desconecta el cargador ahora!',
      details,
    );
    _batteryFullActive = true;

    // NO reproducir sonido aquí - AlarmService se encarga de eso
    // Solo mostrar la notificación para que aparezca en la barra
  }

  /// Cancela la notificación / alarma de batería llena
  Future<void> cancelBatteryFull() async {
    if (_testMode) return;
    try {
      await _notifications?.cancel(0); // id batería llena
      await _notifications?.cancel(900); // id foreground alarma
    } catch (_) {}
    _batteryFullActive = false;
  }

  /// Reproduce un sonido para previsualización
  Future<void> previewSound(NotificationSound sound) async {
    if (_testMode) return;
    try {
      if (sound.type == SoundType.asset && sound.assetPath != null) {
        await _audioPlayer?.play(
          AssetSource(sound.assetPath!.replaceFirst('assets/', '')),
        );
      } else if (sound.type == SoundType.custom && sound.filePath != null) {
        await _audioPlayer?.play(DeviceFileSource(sound.filePath!));
      }
      // El sonido del sistema no se puede previsualizar fácilmente
    } catch (e) {
      // Ignorar errores
    }
  }

  /// Detiene cualquier reproducción actual
  Future<void> stopSound() async {
    if (_testMode) return;
    try {
      await _audioPlayer?.stop();
    } catch (e) {
      // Ignorar errores
    }
  }

  /// Cancela todas las notificaciones activas
  Future<void> cancelAll() async {
    if (_testMode) return;
    await _notifications?.cancelAll();
    _batteryFullActive = false;
  }

  /// Muestra notificación de recordatorio periódico
  Future<void> showReminderNotification(String message) async {
    if (await _isQuietHours()) {
      return; // Silenciar durante No molestar
    }
    final androidDetails = AndroidNotificationDetails(
      'battery_reminder',
      'Recordatorio de desconexión',
      channelDescription:
          'Recordatorios periódicos para desconectar el cargador',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 300]),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'open_app',
          'Abrir app',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          'snooze_1h',
          'Silenciar 1h',
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    if (_testMode) return;
    await _notifications?.show(
      1, // ID diferente para recordatorios
      '⚠️ Recordatorio',
      message,
      details,
    );
  }

  /// Muestra mensaje de agradecimiento cuando se desconecta el cargador
  Future<void> showThankYouNotification() async {
    if (await _isQuietHours()) {
      return; // Silenciar durante No molestar
    }
    const androidDetails = AndroidNotificationDetails(
      'battery_thankyou',
      'Mensaje de agradecimiento',
      channelDescription: 'Agradecimiento por desconectar el cargador',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      styleInformation: BigTextStyleInformation(
        '¡Gracias por cuidar tu batería! Desconectar el cargador al 100% ayuda a prolongar su vida útil. 💚',
      ),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: false,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    if (_testMode) return;
    await _notifications?.show(
      2, // ID único para mensaje de agradecimiento
      '💚 ¡Tu batería te lo agradece!',
      '¡Gracias por cuidar tu batería!',
      details,
    );
  }

  /// Libera recursos
  void dispose() {
    _audioPlayer?.dispose();
  }

  Future<bool> _isQuietHours() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('quiet_enabled') ?? false;
      if (!enabled) return false;
      final start = prefs.getInt('quiet_start') ?? 22;
      final end = prefs.getInt('quiet_end') ?? 7;
      final now = DateTime.now();
      final h = now.hour;
      if (start <= end) {
        return h >= start && h < end;
      } else {
        // Rango cruza medianoche (p. ej., 22-07)
        return h >= start || h < end;
      }
    } catch (_) {
      return false;
    }
  }

  /// Helper puramente lógico para pruebas de Quiet Hours.
  /// Retorna true si la hora actual (nowHour) cae dentro del rango.
  @visibleForTesting
  static bool evaluateQuietHours({
    required bool enabled,
    required int startHour,
    required int endHour,
    required int nowHour,
  }) {
    if (!enabled) return false;
    if (startHour == endHour) return false; // rango nulo
    if (startHour < 0 || startHour > 23 || endHour < 0 || endHour > 23) {
      return false; // valores inválidos
    }
    if (startHour <= endHour) {
      return nowHour >= startHour && nowHour < endHour;
    } else {
      // Cruza medianoche
      return nowHour >= startHour || nowHour < endHour;
    }
  }
}
