/// Modelo para una sesión de carga
class ChargeSession {
  final DateTime startTime;
  final DateTime endTime;
  final int startLevel;
  final int endLevel;
  final Duration duration;

  ChargeSession({
    required this.startTime,
    required this.endTime,
    required this.startLevel,
    required this.endLevel,
    required this.duration,
  });

  /// Porcentaje cargado en esta sesión
  int get chargedPercentage => endLevel - startLevel;

  /// Convierte a JSON para guardar
  Map<String, dynamic> toJson() {
    return {
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'startLevel': startLevel,
      'endLevel': endLevel,
      'durationMinutes': duration.inMinutes,
    };
  }

  /// Crea desde JSON
  factory ChargeSession.fromJson(Map<String, dynamic> json) {
    return ChargeSession(
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      startLevel: json['startLevel'] as int,
      endLevel: json['endLevel'] as int,
      duration: Duration(minutes: json['durationMinutes'] as int),
    );
  }

  /// Formatea la duración de manera legible
  String get formattedDuration {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}min';
    }
    return '${duration.inMinutes}min';
  }

  /// Formatea la fecha de inicio
  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDay = DateTime(startTime.year, startTime.month, startTime.day);

    if (sessionDay == today) {
      return 'Hoy ${_formatTime(startTime)}';
    } else if (sessionDay == today.subtract(const Duration(days: 1))) {
      return 'Ayer ${_formatTime(startTime)}';
    } else {
      return '${startTime.day}/${startTime.month}/${startTime.year} ${_formatTime(startTime)}';
    }
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
