import 'dart:async';
import 'dart:isolate';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

// Callback global requerido por flutter_foreground_task
// Este handler SOLO monitorea el nivel de batería en segundo plano
// NO muestra notificaciones - esas se manejan desde BatteryProvider/NotificationService
class BatteryForegroundHandler extends TaskHandler {
  final Battery _battery = Battery();
  int _lastLevel = -1;

  @override
  Future<void> onStart(DateTime timestamp, SendPort? sendPort) async {
    // Inicialización mínima - no necesitamos notificaciones aquí
  }

  @override
  Future<void> onRepeatEvent(DateTime timestamp, SendPort? sendPort) async {
    try {
      final level = await _battery.batteryLevel;
      // Solo notificar cambios de nivel al puerto
      if (_lastLevel != level) {
        sendPort?.send({'level': level});
        _lastLevel = level;
      }
      // NO mostramos notificaciones aquí - se manejan en BatteryProvider
    } catch (_) {}
  }

  @override
  Future<void> onDestroy(DateTime timestamp, SendPort? sendPort) async {}

  // Botones de notificación
  void onNotificationButtonPressed(String id) async {
    if (id == 'stop_service') {
      await FlutterForegroundTask.stopService();
    }
  }
}

// Configuración helper
ForegroundTaskOptions foregroundOptions = const ForegroundTaskOptions(
  interval: 15000,
  isOnceEvent: false,
  autoRunOnBoot: true,
  allowWakeLock: true,
  allowWifiLock: false,
);

// Callback de inicio requerido por el plugin
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(BatteryForegroundHandler());
}
