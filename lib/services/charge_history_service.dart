import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/charge_session.dart';

/// Servicio para gestionar el historial de sesiones de carga
class ChargeHistoryService {
  static const String _historyKey = 'charge_history';
  static const int _maxSessions = 50; // Máximo de sesiones a guardar

  final List<ChargeSession> _sessions = [];
  DateTime? _currentChargeStart;
  int? _currentStartLevel;
  bool _isCharging = false;

  List<ChargeSession> get sessions => List.unmodifiable(_sessions);

  /// Inicializa el servicio cargando el historial
  Future<void> initialize() async {
    await _loadHistory();
  }

  /// Inicia una nueva sesión de carga
  void startChargeSession(int currentLevel) {
    if (!_isCharging) {
      _currentChargeStart = DateTime.now();
      _currentStartLevel = currentLevel;
      _isCharging = true;
    }
  }

  /// Finaliza la sesión de carga actual
  Future<void> endChargeSession(int finalLevel) async {
    if (_isCharging &&
        _currentChargeStart != null &&
        _currentStartLevel != null) {
      final endTime = DateTime.now();
      final duration = endTime.difference(_currentChargeStart!);

      // Solo guardar si la carga duró al menos 1 minuto y cargó al menos 1%
      if (duration.inMinutes >= 1 && finalLevel > _currentStartLevel!) {
        final session = ChargeSession(
          startTime: _currentChargeStart!,
          endTime: endTime,
          startLevel: _currentStartLevel!,
          endLevel: finalLevel,
          duration: duration,
        );

        _sessions.insert(
          0,
          session,
        ); // Agregar al inicio (más reciente primero)

        // Mantener solo las últimas N sesiones
        if (_sessions.length > _maxSessions) {
          _sessions.removeRange(_maxSessions, _sessions.length);
        }

        await _saveHistory();
      }

      _isCharging = false;
      _currentChargeStart = null;
      _currentStartLevel = null;
    }
  }

  /// Obtiene estadísticas del historial
  Map<String, dynamic> getStatistics() {
    if (_sessions.isEmpty) {
      return {
        'totalSessions': 0,
        'averageDuration': Duration.zero,
        'averageCharge': 0.0,
        'totalChargeTime': Duration.zero,
      };
    }

    final totalMinutes = _sessions.fold<int>(
      0,
      (sum, session) => sum + session.duration.inMinutes,
    );

    final totalCharge = _sessions.fold<int>(
      0,
      (sum, session) => sum + session.chargedPercentage,
    );

    return {
      'totalSessions': _sessions.length,
      'averageDuration': Duration(minutes: totalMinutes ~/ _sessions.length),
      'averageCharge': totalCharge / _sessions.length,
      'totalChargeTime': Duration(minutes: totalMinutes),
    };
  }

  /// Limpia todo el historial
  Future<void> clearHistory() async {
    _sessions.clear();
    await _saveHistory();
  }

  /// Guarda el historial en SharedPreferences
  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _sessions.map((s) => jsonEncode(s.toJson())).toList();
      await prefs.setStringList(_historyKey, jsonList);
    } catch (e) {
      print('Error guardando historial: $e');
    }
  }

  /// Carga el historial desde SharedPreferences
  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_historyKey) ?? [];

      _sessions.clear();
      for (final jsonString in jsonList) {
        try {
          final json = jsonDecode(jsonString) as Map<String, dynamic>;
          _sessions.add(ChargeSession.fromJson(json));
        } catch (e) {
          print('Error deserializando sesión: $e');
        }
      }
    } catch (e) {
      print('Error cargando historial: $e');
    }
  }
}
