import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'notification_service.dart';
import 'charge_history_service.dart';

/// Servicio que monitorea continuamente el estado de la batería
class BatteryMonitorService {
  static final BatteryMonitorService _instance =
      BatteryMonitorService._internal();
  factory BatteryMonitorService() => _instance;
  BatteryMonitorService._internal();

  final Battery _battery = Battery();
  final NotificationService _notificationService = NotificationService();
  final ChargeHistoryService _historyService = ChargeHistoryService();

  StreamSubscription<BatteryState>? _batteryStateSubscription;
  Timer? _pollingTimer;
  Timer? _reminderTimer;

  int _currentLevel = 0;
  BatteryState _currentState = BatteryState.unknown;
  bool _notificationSent = false;
  bool _isMonitoring = false;

  String? _customMessage;
  bool _reminderEnabled = false;
  int _reminderIntervalMinutes = 3;
  bool _wasCharging = false;

  final StreamController<int> _levelController =
      StreamController<int>.broadcast();
  final StreamController<BatteryState> _stateController =
      StreamController<BatteryState>.broadcast();

  Stream<int> get levelStream => _levelController.stream;
  Stream<BatteryState> get stateStream => _stateController.stream;
  int get currentLevel => _currentLevel;
  BatteryState get currentState => _currentState;
  bool get isMonitoring => _isMonitoring;
  ChargeHistoryService get historyService => _historyService;

  void setCustomMessage(String? message) {
    _customMessage = message;
  }

  void setReminder(bool enabled, int intervalMinutes) {
    _reminderEnabled = enabled;
    _reminderIntervalMinutes = intervalMinutes;
    _updateReminderTimer();
  }

  Future<void> startMonitoring() async {
    if (_isMonitoring) return;
    await _historyService.initialize();
    _isMonitoring = true;
    await _updateBatteryLevel();

    _batteryStateSubscription = _battery.onBatteryStateChanged.listen((state) {
      _handleBatteryStateChange(state);
      _currentState = state;
      _stateController.add(state);
      _updateBatteryLevel();
    });

    // Solo hacer polling si está cargando (optimización de batería)
    _startPollingIfCharging();
  }

  void stopMonitoring() {
    _isMonitoring = false;
    _batteryStateSubscription?.cancel();
    _pollingTimer?.cancel();
    _reminderTimer?.cancel();
  }

  Future<void> _updateBatteryLevel() async {
    try {
      final level = await _battery.batteryLevel;
      if (_currentLevel != level) {
        _currentLevel = level;
        _levelController.add(level);
        await _checkIfShouldNotify();
      }
    } catch (_) {}
  }

  void _handleBatteryStateChange(BatteryState newState) async {
    final isNowCharging =
        newState == BatteryState.charging || newState == BatteryState.full;

    if (isNowCharging && !_wasCharging) {
      _historyService.startChargeSession(_currentLevel);
      _updateReminderTimer();
      _startPollingIfCharging(); // Iniciar polling cuando comienza a cargar
    }

    if (!isNowCharging && _wasCharging) {
      // Fin de sesión de carga
      _historyService.endChargeSession(_currentLevel);
      // Cancelar recordatorios
      _reminderTimer?.cancel();
      // Detener polling para ahorrar batería
      _pollingTimer?.cancel();
      // Cancelar notificación de batería llena y sonido
      await _notificationService.cancelBatteryFull();
      await _notificationService.stopSound();
      // Notificación de agradecimiento si fue carga completa
      if (_currentLevel >= 100) {
        _notificationService.showThankYouNotification();
      }
      // Reiniciar ciclo para permitir futuras alarmas
      _notificationSent = false;
    }

    _wasCharging = isNowCharging;
  }

  void _updateReminderTimer() {
    _reminderTimer?.cancel();
    if (_reminderEnabled && _wasCharging && _currentLevel >= 100) {
      _reminderTimer = Timer.periodic(
        Duration(minutes: _reminderIntervalMinutes),
        (_) {
          if (_currentLevel >= 100 && _wasCharging) {
            _notificationService.showReminderNotification(
              _customMessage ?? '¡Desconecta el cargador ahora!',
            );
          }
        },
      );
    }
  }

  Future<void> _checkIfShouldNotify() async {
    if (_currentLevel >= 100 && !_notificationSent) {
      // La notificación ahora la dispara BatteryProvider directamente
      // para evitar duplicación y mantener toda la lógica centralizada
      _notificationSent = true;
      _updateReminderTimer();
    }
    if (_currentLevel < 100) {
      _notificationSent = false;
    }
  }

  Future<void> refreshBatteryLevel() async => _updateBatteryLevel();

  /// Inicia el polling solo si el dispositivo está cargando (optimización de batería)
  void _startPollingIfCharging() {
    final isCharging =
        _currentState == BatteryState.charging ||
        _currentState == BatteryState.full;

    if (isCharging && _isMonitoring) {
      _pollingTimer?.cancel();
      _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _updateBatteryLevel();
      });
    }
  }

  void dispose() {
    stopMonitoring();
    _levelController.close();
    _stateController.close();
  }
}
