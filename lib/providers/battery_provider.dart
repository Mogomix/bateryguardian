import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:battery_plus/battery_plus.dart';
import '../models/notification_sound.dart';
import '../models/charge_session.dart';
import '../services/battery_monitor_service.dart';
import '../services/notification_service.dart';
import '../services/alarm_service.dart';
import '../services/battery_optimization_service.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../background/foreground_task_handler.dart';

/// Provider principal que gestiona el estado de la aplicación
class BatteryProvider with ChangeNotifier {
  static const MethodChannel _chargerChannel = MethodChannel(
    'battery_guardian/charger',
  );
  static const MethodChannel _batteryStatsChannel = MethodChannel(
    'battery_guardian/battery_stats',
  );
  final BatteryMonitorService _batteryService;
  final NotificationService _notificationService;
  final AlarmService _alarmService;
  final BatteryOptimizationService _optimizationService;

  BatteryProvider({
    BatteryMonitorService? batteryMonitorService,
    NotificationService? notificationService,
    AlarmService? alarmService,
    BatteryOptimizationService? optimizationService,
    bool testMode = false,
  }) : _batteryService = batteryMonitorService ?? BatteryMonitorService(),
       _notificationService = notificationService ?? NotificationService(),
       _alarmService = alarmService ?? AlarmService(),
       _optimizationService =
           optimizationService ?? BatteryOptimizationService(),
       _testMode = testMode {
    if (_testMode) {
      // Activar modo test en servicios para evitar inicializaciones de plugins
      _alarmService.initialize(testMode: true);
      _notificationService.initialize(testMode: true);
    }
  }

  // Callbacks solo para pruebas
  void Function()? _onAlarmStartedTest;
  void Function()? _onBatteryFullNotifiedTest;
  final bool _testMode;

  @visibleForTesting
  void setTestCallbacks({
    void Function()? onAlarmStarted,
    void Function()? onBatteryFullNotified,
  }) {
    _onAlarmStartedTest = onAlarmStarted;
    _onBatteryFullNotifiedTest = onBatteryFullNotified;
  }

  StreamSubscription<int>? _levelSub;
  StreamSubscription<BatteryState>? _stateSub;

  // Estado de batería
  int _batteryLevel = 0;
  BatteryState _batteryState = BatteryState.unknown;
  BatteryState? _previousBatteryState; // Para detectar cambios de estado

  // Sonidos disponibles
  List<NotificationSound> _availableNotificationSounds = [
    ...NotificationSound.notificationSounds,
  ];
  List<NotificationSound> _availableAlarmSounds = [
    ...NotificationSound.alarmSounds,
  ];
  NotificationSound _selectedNotificationSound =
      NotificationSound.defaultNotification;
  NotificationSound _selectedAlarmSound = NotificationSound.defaultAlarm;

  // Mensaje personalizado
  String _customMessage = '¡Desconecta el cargador ahora!';

  // Recordatorio
  bool _reminderEnabled = false;
  int _reminderIntervalMinutes = 3;

  // Configuración
  bool _isMonitoring = false;
  // No molestar
  bool _quietHoursEnabled = false;
  int _quietStartHour = 22;
  int _quietEndHour = 7;
  // Alarma
  bool _alarmEnabled = true;
  bool _isPreviewPlaying = false;
  final List<_ChargeSample> _chargeSamples = [];
  bool _backgroundMonitoringEnabled = false;
  bool _ignoringBatteryOptimizations = false;
  int _foregroundIntervalSeconds =
      15; // intervalo configurable del servicio foreground
  bool _isForegroundRunning = false; // rastrear estado del foreground service
  bool _batteryFullNotificationSent = false; // flag para evitar duplicación
  bool _optimizationPrompted = false; // evitar solicitar repetidamente
  DateTime?
  _timeReached100; // timestamp cuando alcanza 100% para calcular tiempo extra

  // Getters
  int get batteryLevel => _batteryLevel;
  BatteryState get batteryState => _batteryState;
  List<NotificationSound> get availableNotificationSounds =>
      _availableNotificationSounds;
  List<NotificationSound> get availableAlarmSounds => _availableAlarmSounds;
  NotificationSound get selectedNotificationSound => _selectedNotificationSound;
  NotificationSound get selectedAlarmSound => _selectedAlarmSound;
  String get customMessage => _customMessage;
  bool get isMonitoring => _isMonitoring;
  bool get reminderEnabled => _reminderEnabled;
  int get reminderIntervalMinutes => _reminderIntervalMinutes;
  bool get quietHoursEnabled => _quietHoursEnabled;
  int get quietStartHour => _quietStartHour;
  int get quietEndHour => _quietEndHour;
  bool get alarmEnabled => _alarmEnabled;
  bool get isAlarmActive => _alarmService.isAlarmActive;
  NotificationSound get alarmSound => _selectedAlarmSound;
  bool get isPreviewPlaying => _isPreviewPlaying;
  Duration? get estimatedTimeToFull => _computeEstimatedTimeToFull();
  bool get backgroundMonitoringEnabled => _backgroundMonitoringEnabled;
  bool get ignoringBatteryOptimizations => _ignoringBatteryOptimizations;
  int get foregroundIntervalSeconds => _foregroundIntervalSeconds;
  NotificationService get notificationService => _notificationService;

  /// Tiempo que lleva cargando después de alcanzar 100%
  Duration? get timeChargingAfter100 {
    if (_timeReached100 == null || _batteryLevel < 100) return null;
    final isCharging =
        _batteryState == BatteryState.charging ||
        _batteryState == BatteryState.full;
    if (!isCharging) return null;
    return DateTime.now().difference(_timeReached100!);
  }

  /// Obtiene las sesiones de carga
  List<ChargeSession> get chargeSessions =>
      _batteryService.historyService.sessions;

  /// Obtiene las estadísticas de carga
  Map<String, dynamic> get chargeStatistics =>
      _batteryService.historyService.getStatistics();

  /// Texto descriptivo del estado de batería
  String get batteryStateText {
    switch (_batteryState) {
      case BatteryState.charging:
        return 'Cargando';
      case BatteryState.full:
        return 'Completa';
      case BatteryState.discharging:
        return 'En uso';
      case BatteryState.connectedNotCharging:
        return 'Conectada';
      default:
        return 'Desconocido';
    }
  }

  /// Color según el nivel de batería
  Color get batteryColor {
    if (_batteryLevel >= 80) return const Color(0xFF4CAF50); // Verde
    if (_batteryLevel >= 50) return const Color(0xFFFFC107); // Amarillo
    if (_batteryLevel >= 20) return const Color(0xFFFF9800); // Naranja
    return const Color(0xFFF44336); // Rojo
  }

  /// Inicializa el provider
  Future<void> initialize({bool forceStart = false}) async {
    if (_testMode) {
      // En pruebas, evitar inicializaciones de plugins y streams
      await _loadSettings();
      _isMonitoring = false;
      notifyListeners();
      return;
    }
    await _alarmService.initialize();
    await _notificationService.initialize();
    await _loadSettings();
    await _checkNativeMonitoringStatus(); // Verificar si nativo está monitoreando
    await _startMonitoring();

    // Obtener estado actual de batería
    _batteryLevel = _batteryService.currentLevel;
    _batteryState = _batteryService.currentState;

    // Si está cargando O se forzó inicio, activar foreground service
    final isCharging = _batteryState == BatteryState.charging;
    if (forceStart || isCharging) {
      _backgroundMonitoringEnabled = true;
      _startForegroundService();
      _isForegroundRunning = true;
      _checkAlarmConditions();
    }

    // Escuchar evento de cargador conectado desde nativo
    _chargerChannel.setMethodCallHandler((call) async {
      if (call.method == 'charger_connected') {
        if (_testMode) return;
        if (!_isMonitoring) {
          await _startMonitoring();
        }
        _backgroundMonitoringEnabled = true;
        _startForegroundService();
        _isForegroundRunning = true;
        _checkAlarmConditions();

        notifyListeners();
      }
    });

    // Estado optimización batería
    _ignoringBatteryOptimizations = await _optimizationService
        .isIgnoringOptimizations();

    notifyListeners();
  }

  void _onAlarmStateChanged() {
    notifyListeners();
  }

  /// Inicia el monitoreo de batería
  Future<void> _startMonitoring() async {
    _batteryService.setCustomMessage(_customMessage);
    _batteryService.setReminder(_reminderEnabled, _reminderIntervalMinutes);
    await _batteryService.startMonitoring();
    _isMonitoring = true;

    _levelSub = _batteryService.levelStream.listen((level) {
      _batteryLevel = level;
      _checkAlarmConditions();
      notifyListeners();
    });

    _stateSub = _batteryService.stateStream.listen((state) {
      final wasCharging =
          _previousBatteryState == BatteryState.charging ||
          _previousBatteryState == BatteryState.full;
      final isNowCharging =
          state == BatteryState.charging || state == BatteryState.full;

      // Detectar conexión de cargador (transición a cargando)
      // Solo si nativo no está monitoreando (evitar duplicados)
      if (!wasCharging && isNowCharging) {
        _batteryService.historyService.startChargeSession(_batteryLevel);
      }

      // Detectar desconexión de cargador (transición desde cargando)
      if (wasCharging && !isNowCharging) {
        _batteryService.historyService.endChargeSession(_batteryLevel);
        _batteryFullNotificationSent = false; // Reset para próxima sesión
      }

      _batteryState = state;
      _previousBatteryState = state;
      _recordChargeSample();
      _checkAlarmConditions();
      notifyListeners();
    });

    // Obtener valores iniciales
    _batteryLevel = _batteryService.currentLevel;
    _batteryState = _batteryService.currentState;
    notifyListeners();
  }

  void _recordChargeSample() {
    if (_batteryState == BatteryState.charging && _batteryLevel < 100) {
      _chargeSamples.add(_ChargeSample(DateTime.now(), _batteryLevel));
    }
  }

  /// Verifica si debe activar la alarma y gestiona monitoreo según cargador
  void _checkAlarmConditions() {
    final isCharging =
        _batteryState == BatteryState.charging ||
        _batteryState == BatteryState.full;

    // Notificación al llegar a 100% (solo una vez)
    if (_batteryLevel >= 100 && isCharging && !_batteryFullNotificationSent) {
      _batteryFullNotificationSent = true;
      _timeReached100 =
          DateTime.now(); // Registrar momento para calcular tiempo extra
      _notificationService.showBatteryFullNotification(
        _selectedNotificationSound,
        customMessage: _customMessage,
      );
    }

    // Alarma solo si está al 100% y cargando
    if (_batteryLevel >= 100 && isCharging && _alarmEnabled) {
      _alarmService.startAlarm();
    } else if (_batteryLevel < 100 || !isCharging) {
      _alarmService.stopAlarm();
      _notificationService.cancelBatteryFull(); // cancelar notificación también
      _batteryFullNotificationSent = false; // resetear para futuras cargas
      _timeReached100 = null; // resetear timestamp
    }

    // Control del monitoreo foreground: solo activo si está cargando
    if (_backgroundMonitoringEnabled) {
      if (isCharging && !_isForegroundRunning) {
        _startForegroundService();
        _isForegroundRunning = true;
      } else if (!isCharging && _isForegroundRunning) {
        _stopForegroundService();
        _isForegroundRunning = false;
      }
    }
  }

  /// Verifica si el servicio nativo está monitoreando y sincroniza estado
  Future<void> _checkNativeMonitoringStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Si nativo señalizó batería llena (100%), lanzar alarma en Flutter
      final batteryFullHandled =
          prefs.getBool('flutter.battery_full_handled') ?? true;
      final batteryFullAt = prefs.getInt('flutter.battery_full_at') ?? 0;

      // Solo procesar si NO ha sido manejado y timestamp es reciente (últimos 5 min)
      if (!batteryFullHandled && batteryFullAt > 0) {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final elapsedSeconds = now - batteryFullAt;

        if (elapsedSeconds < 300 && _alarmEnabled) {
          // Menos de 5 minutos - es válido
          _alarmService.startAlarm();
          // Marcar como manejado
          await prefs.setBool('flutter.battery_full_handled', true);
        }
      }
    } catch (e) {
      // Ignorar errores silenciosamente
    }
  }

  /// Actualiza manualmente el nivel de batería
  Future<void> refreshBattery() async {
    await _batteryService.refreshBatteryLevel();
  }

  /// Abre la configuración de uso de batería del sistema
  Future<void> openBatteryUsageSettings() async {
    try {
      await _batteryStatsChannel.invokeMethod('openBatteryUsageSettings');
    } catch (e) {
      // Error al abrir configuración
    }
  }

  /// Cambia el sonido de notificación seleccionado
  Future<void> selectNotificationSound(NotificationSound sound) async {
    _selectedNotificationSound = sound;
    await _saveSettings();
    notifyListeners();
  }

  /// Cambia el sonido de alarma seleccionado
  Future<void> selectAlarmSound(NotificationSound sound) async {
    _selectedAlarmSound = sound;
    await _alarmService.setAlarmSound(sound);
    await _saveSettings();
    notifyListeners();
  }

  /// Actualiza el mensaje personalizado de notificación
  Future<void> setCustomMessage(String message) async {
    _customMessage = message;
    _batteryService.setCustomMessage(message);
    await _saveSettings();
    notifyListeners();
  }

  /// Marca que los permisos han sido completados
  Future<void> markPermissionsGranted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('permissions_granted', true);
  }

  /// Activa o desactiva el recordatorio periódico
  Future<void> setReminder(bool enabled, int intervalMinutes) async {
    _reminderEnabled = enabled;
    _reminderIntervalMinutes = intervalMinutes;
    _batteryService.setReminder(enabled, intervalMinutes);
    await _saveSettings();
    notifyListeners();
  }

  /// Configura horario de no molestar
  Future<void> setQuietHours({
    required bool enabled,
    required int startHour,
    required int endHour,
  }) async {
    _quietHoursEnabled = enabled;
    _quietStartHour = startHour;
    _quietEndHour = endHour;
    await _saveSettings();
    notifyListeners();
  }

  /// Activa o desactiva la alarma
  Future<void> setAlarmEnabled(bool enabled) async {
    _alarmEnabled = enabled;
    await _alarmService.setAlarmEnabled(enabled);
    await _saveSettings();
    notifyListeners();

    // Verificar condiciones después de cambiar configuración
    _checkAlarmConditions();
  }

  /// Desactiva la alarma cuando el usuario la apaga
  Future<void> dismissAlarm() async {
    await _alarmService.stopAlarm();
    await _notificationService.cancelBatteryFull();
    _batteryFullNotificationSent =
        false; // permitir nueva notificación en próxima carga
    notifyListeners();
  }

  /// Pospone la alarma
  Future<void> snoozeAlarm(int minutes) async {
    await _alarmService.snoozeAlarm(minutes);
  }

  /// Simula inmediatamente el evento de batería llena (solo pruebas)
  Future<void> simulateBatteryFull() async {
    // Ajustar estado interno
    _batteryLevel = 100;
    _batteryState = BatteryState.charging; // considerar como enchufado
    _batteryFullNotificationSent = false; // permitir notificación
    notifyListeners();

    // Dispara notificación y alarma
    _checkAlarmConditions();

    // Callbacks de prueba
    if (_alarmEnabled && _alarmService.isAlarmActive) {
      _onAlarmStartedTest?.call();
    }
    if (_batteryFullNotificationSent) {
      _onBatteryFullNotifiedTest?.call();
    }
  }

  /// Método auxiliar para pruebas: insertar muestra de carga manual
  @visibleForTesting
  void debugAddChargeSample(DateTime timestamp, int level) {
    _chargeSamples.add(_ChargeSample(timestamp, level));
  }

  /// Ajusta manualmente estado y nivel de batería (solo pruebas)
  @visibleForTesting
  void setBatteryStateForTest(BatteryState state, int level) {
    _batteryState = state;
    _batteryLevel = level;
  }

  /// Limpia el historial de cargas
  Future<void> clearHistory() async {
    await _batteryService.historyService.clearHistory();
    notifyListeners();
  }

  /// Reproduce el sonido seleccionado para previsualización
  Future<void> previewSound(NotificationSound sound) async {
    _isPreviewPlaying = true;
    await _notificationService.previewSound(sound);
    notifyListeners();
  }

  /// Detiene la reproducción de sonido
  Future<void> stopSound() async {
    await _notificationService.stopSound();
    _isPreviewPlaying = false;
    notifyListeners();
  }

  Duration? _computeEstimatedTimeToFull() {
    if (_batteryState != BatteryState.charging) return null;
    if (_batteryLevel >= 100) return Duration.zero;
    // Mantener muestras recientes (últimos 10 minutos)
    final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
    _chargeSamples.removeWhere((s) => s.timestamp.isBefore(cutoff));
    if (_chargeSamples.length < 3) return null;
    final t0 = _chargeSamples.first.timestamp;
    final xs = <double>[];
    final ys = <double>[];
    for (final s in _chargeSamples) {
      final minutes = s.timestamp.difference(t0).inSeconds / 60.0;
      xs.add(minutes);
      ys.add(s.level.toDouble());
    }
    final n = xs.length;
    final sumX = xs.reduce((a, b) => a + b);
    final sumY = ys.reduce((a, b) => a + b);
    double sumXY = 0;
    double sumX2 = 0;
    for (int i = 0; i < n; i++) {
      sumXY += xs[i] * ys[i];
      sumX2 += xs[i] * xs[i];
    }
    final denom = (n * sumX2) - (sumX * sumX);
    if (denom == 0) return null;
    final m = ((n * sumXY) - (sumX * sumY)) / denom;
    if (m <= 0) return null;
    final currentLevel = _batteryLevel.toDouble();
    final minutesRemaining = (100 - currentLevel) / m;
    if (minutesRemaining.isNaN ||
        minutesRemaining.isInfinite ||
        minutesRemaining < 0)
      return null;
    return Duration(minutes: minutesRemaining.round());
  }

  /// Permite al usuario seleccionar un archivo de audio personalizado
  Future<void> addCustomSound() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;
        final fileName = result.files.single.name;

        // Crear nuevo sonido personalizado
        final customSound = NotificationSound(
          id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
          name: fileName,
          filePath: filePath,
          type: SoundType.custom,
        );

        _availableNotificationSounds.add(customSound);
        await _saveSettings();
        notifyListeners();
      }
    } catch (e) {
      // Error al seleccionar archivo
      debugPrint('Error al seleccionar archivo: $e');
    }
  }

  /// Permite al usuario seleccionar un archivo de audio para la alarma
  Future<void> addCustomAlarmSound() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final filePath = result.files.single.path!;
        final fileName = result.files.single.name;

        final customSound = NotificationSound(
          id: 'alarm_custom_${DateTime.now().millisecondsSinceEpoch}',
          name: fileName,
          filePath: filePath,
          type: SoundType.custom,
        );

        _availableAlarmSounds.add(customSound);
        await _saveSettings();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error al seleccionar archivo: $e');
    }
  }

  /// Elimina un sonido personalizado
  Future<void> removeCustomSound(NotificationSound sound) async {
    if (sound.type != SoundType.custom) return;

    _availableNotificationSounds.remove(sound);

    // Si era el seleccionado, volver al default
    if (_selectedNotificationSound == sound) {
      await selectNotificationSound(NotificationSound.defaultNotification);
    }

    await _saveSettings();
    notifyListeners();
  }

  /// Elimina un sonido personalizado de alarma
  Future<void> removeCustomAlarmSound(NotificationSound sound) async {
    if (sound.type != SoundType.custom) return;

    _availableAlarmSounds.remove(sound);

    if (_selectedAlarmSound == sound) {
      await selectAlarmSound(NotificationSound.defaultAlarm);
    }

    await _saveSettings();
    notifyListeners();
  }

  /// Guarda configuración en almacenamiento persistente
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Guardar sonidos seleccionados
      await prefs.setString(
        'selected_notification_sound',
        jsonEncode(_selectedNotificationSound.toJson()),
      );
      await prefs.setString(
        'selected_alarm_sound',
        jsonEncode(_selectedAlarmSound.toJson()),
      );

      // Guardar sonidos personalizados
      final customSounds = _availableNotificationSounds
          .where((s) => s.type == SoundType.custom)
          .map((s) => jsonEncode(s.toJson()))
          .toList();
      await prefs.setStringList('custom_sounds', customSounds);

      final customAlarmSounds = _availableAlarmSounds
          .where((s) => s.type == SoundType.custom)
          .map((s) => jsonEncode(s.toJson()))
          .toList();
      await prefs.setStringList('custom_alarm_sounds', customAlarmSounds);

      // Guardar mensaje personalizado
      await prefs.setString('custom_message', _customMessage);

      // Guardar configuración de recordatorio
      await prefs.setBool('reminder_enabled', _reminderEnabled);
      await prefs.setInt('reminder_interval', _reminderIntervalMinutes);
      // Guardar no molestar
      await prefs.setBool('quiet_enabled', _quietHoursEnabled);
      await prefs.setInt('quiet_start', _quietStartHour);
      await prefs.setInt('quiet_end', _quietEndHour);

      // Guardar configuración de alarma
      await prefs.setBool('alarm_enabled', _alarmEnabled);
      await prefs.setBool('optimization_prompted', _optimizationPrompted);
      // Guardar monitoreo en segundo plano
      await prefs.setBool(
        'background_monitoring_enabled',
        _backgroundMonitoringEnabled,
      );
      await prefs.setInt(
        'foreground_interval_seconds',
        _foregroundIntervalSeconds,
      );
    } catch (e) {
      debugPrint('Error al guardar configuración: $e');
    }
  }

  /// Carga configuración desde almacenamiento persistente
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Cargar sonidos seleccionados
      final selectedNotificationJson = prefs.getString(
        'selected_notification_sound',
      );
      if (selectedNotificationJson != null) {
        _selectedNotificationSound = NotificationSound.fromJson(
          jsonDecode(selectedNotificationJson) as Map<String, dynamic>,
        );
      }

      final selectedAlarmJson = prefs.getString('selected_alarm_sound');
      if (selectedAlarmJson != null) {
        _selectedAlarmSound = NotificationSound.fromJson(
          jsonDecode(selectedAlarmJson) as Map<String, dynamic>,
        );
      }

      // Cargar sonidos personalizados
      final customSoundsJson = prefs.getStringList('custom_sounds') ?? [];
      final customSounds = customSoundsJson
          .map(
            (json) => NotificationSound.fromJson(
              jsonDecode(json) as Map<String, dynamic>,
            ),
          )
          .toList();

      final customAlarmSoundsJson =
          prefs.getStringList('custom_alarm_sounds') ?? [];
      final customAlarmSounds = customAlarmSoundsJson
          .map(
            (json) => NotificationSound.fromJson(
              jsonDecode(json) as Map<String, dynamic>,
            ),
          )
          .toList();

      _availableNotificationSounds = [
        ...NotificationSound.notificationSounds,
        ...customSounds,
      ];
      _availableAlarmSounds = [
        ...NotificationSound.alarmSounds,
        ...customAlarmSounds,
      ];

      // Cargar mensaje personalizado
      final savedMessage = prefs.getString('custom_message');
      if (savedMessage != null && savedMessage.isNotEmpty) {
        _customMessage = savedMessage;
      }

      // Cargar configuración de recordatorio
      _reminderEnabled = prefs.getBool('reminder_enabled') ?? false;
      _reminderIntervalMinutes = prefs.getInt('reminder_interval') ?? 5;

      // Cargar no molestar
      _quietHoursEnabled = prefs.getBool('quiet_enabled') ?? false;
      _quietStartHour = prefs.getInt('quiet_start') ?? 22;
      _quietEndHour = prefs.getInt('quiet_end') ?? 7;

      // Cargar configuración de alarma
      _alarmEnabled = prefs.getBool('alarm_enabled') ?? true;
      await _alarmService.setAlarmEnabled(_alarmEnabled);
      await _alarmService.setAlarmSound(_selectedAlarmSound);

      _optimizationPrompted = prefs.getBool('optimization_prompted') ?? false;

      // Cargar monitoreo en segundo plano
      _backgroundMonitoringEnabled =
          prefs.getBool('background_monitoring_enabled') ?? false;
      _foregroundIntervalSeconds =
          prefs.getInt('foreground_interval_seconds') ?? 15;
    } catch (e) {
      debugPrint('Error al cargar configuración: $e');
    }
  }

  @override
  void dispose() {
    _levelSub?.cancel();
    _stateSub?.cancel();
    _alarmService.removeListener(_onAlarmStateChanged);
    _batteryService.dispose();
    if (!_testMode) {
      _notificationService.dispose();
      _alarmService.dispose();
    }
    super.dispose();
  }

  /// Toggle monitoreo en segundo plano
  Future<void> setBackgroundMonitoring(bool enabled) async {
    _backgroundMonitoringEnabled = enabled;
    if (enabled) {
      _startForegroundService();
    } else {
      _stopForegroundService();
    }
    await _saveSettings();
    notifyListeners();
  }

  Future<void> requestDisableBatteryOptimizations() async {
    final ok = await _optimizationService.requestIgnoreOptimizations();
    if (ok) {
      // Re-chequear tras pequeño delay (el usuario debe aceptar diálogo)
      Future.delayed(const Duration(seconds: 2), () async {
        _ignoringBatteryOptimizations = await _optimizationService
            .isIgnoringOptimizations();
        notifyListeners();
      });
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    await _optimizationService.openOptimizationSettings();
  }

  Future<void> setForegroundIntervalSeconds(int seconds) async {
    if (seconds < 5) seconds = 5;
    if (seconds > 120) seconds = 120;
    _foregroundIntervalSeconds = seconds;
    // Solo reiniciar si ya estaba ejecutándose (cargador conectado)
    if (_backgroundMonitoringEnabled && _isForegroundRunning) {
      _stopForegroundService();
      _startForegroundService();
    }
    await _saveSettings();
    notifyListeners();
  }

  void _startForegroundService() {
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'fg_battery_channel',
          channelName: 'Monitoreo batería',
          channelDescription:
              'Servicio para supervisar batería en segundo plano',
          channelImportance: NotificationChannelImportance.HIGH,
          priority: NotificationPriority.HIGH,
          iconData: NotificationIconData(
            resType: ResourceType.mipmap,
            resPrefix: ResourcePrefix.ic,
            name: 'launcher',
          ),
          buttons: [NotificationButton(id: 'stop_service', text: 'Detener')],
        ),
        iosNotificationOptions: IOSNotificationOptions(),
        foregroundTaskOptions: ForegroundTaskOptions(
          interval: _foregroundIntervalSeconds * 1000,
          isOnceEvent: false,
          autoRunOnBoot: true,
          allowWakeLock: true,
          allowWifiLock: false,
        ),
      );

      FlutterForegroundTask.startService(
        notificationTitle: 'Monitoreando batería',
        notificationText: 'Servicio activo',
        callback: startCallback,
      );
    } catch (e) {
      debugPrint('Error iniciando foreground service: $e');
    }
  }

  void _stopForegroundService() {
    try {
      FlutterForegroundTask.stopService();
    } catch (e) {
      debugPrint('Error deteniendo foreground service: $e');
    }
  }
}

class _ChargeSample {
  final DateTime timestamp;
  final int level;
  _ChargeSample(this.timestamp, this.level);
}
