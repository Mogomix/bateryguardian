/// Modelo que representa un tono de notificación disponible
class NotificationSound {
  final String id;
  final String name;
  final String? assetPath; // null para sonido del sistema
  final String? filePath; // Para archivos personalizados del usuario
  final SoundType type;

  const NotificationSound({
    required this.id,
    required this.name,
    this.assetPath,
    this.filePath,
    required this.type,
  });

  /// Sonido por defecto del sistema para notificaciones
  static const defaultNotification = NotificationSound(
    id: 'notification_default',
    name: 'Notificación predeterminada',
    type: SoundType.system,
  );

  /// Sonido por defecto del sistema para alarmas
  static const defaultAlarm = NotificationSound(
    id: 'alarm_app_default',
    name: 'Alarma de la app',
    assetPath: 'assets/sounds/alarm-clock-90867.mp3.mpeg',
    type: SoundType.asset,
  );

  /// Sonidos predefinidos para notificaciones
  static const List<NotificationSound> notificationSounds = [
    defaultNotification,
    NotificationSound(
      id: 'notification_ambient',
      name: 'Ambiente',
      assetPath: 'content://settings/system/notification_sound',
      type: SoundType.system,
    ),
    NotificationSound(
      id: 'notification_pixiedust',
      name: 'Polvo de hadas',
      assetPath: 'content://media/internal/audio/media/46',
      type: SoundType.system,
    ),
  ];

  /// Sonidos predefinidos para alarmas
  static const List<NotificationSound> alarmSounds = [
    defaultAlarm,
    NotificationSound(
      id: 'alarm_system_default',
      name: 'Alarma del sistema',
      assetPath: 'content://settings/system/alarm_alert',
      type: SoundType.system,
    ),
  ];

  /// Convierte a mapa para persistencia
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'assetPath': assetPath,
    'filePath': filePath,
    'type': type.toString(),
  };

  /// Crea desde mapa almacenado
  factory NotificationSound.fromJson(Map<String, dynamic> json) {
    return NotificationSound(
      id: json['id'] as String,
      name: json['name'] as String,
      assetPath: json['assetPath'] as String?,
      filePath: json['filePath'] as String?,
      type: SoundType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => SoundType.system,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationSound &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Tipos de sonido disponibles
enum SoundType {
  system, // Sonido del sistema
  asset, // Incluido en la app
  custom, // Archivo personalizado del usuario
}
