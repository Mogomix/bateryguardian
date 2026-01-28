import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_sound.dart';

/// Servicio para gestionar la alarma cuando la batería alcanza el 100%
class AlarmService with ChangeNotifier {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  AudioPlayer? _audioPlayer; // Lazy para evitar inicializar en test
  bool _testMode = false;
  bool _isAlarmActive = false;
  Timer? _loopTimer;
  bool _alarmEnabled = true;
  NotificationSound _alarmSound = NotificationSound.defaultAlarm;
  DateTime? _snoozedUntil;
  Timer? _snoozeTimer;

  bool get isAlarmActive => _isAlarmActive;
  bool get alarmEnabled => _alarmEnabled;
  NotificationSound get alarmSound => _alarmSound;
  bool get isSnoozed =>
      _snoozedUntil != null && DateTime.now().isBefore(_snoozedUntil!);

  /// Inicializa el servicio y carga configuración
  Future<void> initialize({bool testMode = false}) async {
    _testMode = testMode;
    if (_testMode) {
      // En modo test no inicializamos plugins ni reproducimos audio
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _alarmEnabled = prefs.getBool('alarm_enabled') ?? true;
    _audioPlayer = AudioPlayer();
    _audioPlayer!.setReleaseMode(ReleaseMode.loop);
    _audioPlayer!.setVolume(1.0);
  }

  /// Activa o desactiva la alarma en configuración
  Future<void> setAlarmEnabled(bool enabled) async {
    _alarmEnabled = enabled;
    if (!_testMode) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('alarm_enabled', enabled);
    }
    notifyListeners();

    // Si se desactiva y hay una alarma sonando, detenerla
    if (!enabled && _isAlarmActive) {
      await stopAlarm();
    }
  }

  /// Cambia el sonido de la alarma
  Future<void> setAlarmSound(NotificationSound sound) async {
    _alarmSound = sound;
    if (!_testMode) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('alarm_sound_id', sound.id);
    }
    notifyListeners();
  }

  /// Inicia la alarma con sonido continuo
  Future<void> startAlarm() async {
    if (_testMode) {
      if (!_alarmEnabled || _isAlarmActive) return;
      // Marcar activa sin reproducir sonido
      _isAlarmActive = true;
      notifyListeners();
      return;
    }
    if (!_alarmEnabled || _isAlarmActive) return;
    // Respetar periodo de snooze
    if (isSnoozed) return;

    _isAlarmActive = true;
    notifyListeners();

    try {
      // Lanzar actividad full-screen primero
      try {
        const channel = MethodChannel('battery_guardian/alarm');
        await channel.invokeMethod('launchAlarmActivity');
      } catch (e) {
        debugPrint('Error lanzando alarm activity: $e');
      }

      // Ajustar volumen según modo de sonido del dispositivo
      await _adjustVolumeForRingerMode();

      // Reproducir sonido según el tipo
      await _playAlarmSound();

      // Asegurar que el sonido se repita cada 2 segundos para persistencia
      _loopTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
        if (_isAlarmActive) {
          try {
            await _playAlarmSound();
          } catch (_) {}
        }
      });
    } catch (e) {
      debugPrint('Error iniciando alarma: $e');
      _isAlarmActive = false;
      notifyListeners();
    }
  }

  /// Ajusta el volumen de la alarma según el modo de sonido del dispositivo
  Future<void> _adjustVolumeForRingerMode() async {
    if (_testMode || _audioPlayer == null) return;
    try {
      const platform = MethodChannel('battery_guardian/ringtone');
      final ringerMode = await platform.invokeMethod<int>('getRingerMode');

      // Android ringer modes: 0=silent, 1=vibrate, 2=normal
      if (ringerMode == 0) {
        // Modo silencio: sin sonido (depender solo de vibración de notificación)
        await _audioPlayer!.setVolume(0.0);
      } else if (ringerMode == 1) {
        // Modo vibración: volumen reducido (30%)
        await _audioPlayer!.setVolume(0.3);
      } else {
        // Modo normal: volumen completo
        await _audioPlayer!.setVolume(1.0);
      }
    } catch (e) {
      // Si falla, usar volumen normal
      await _audioPlayer!.setVolume(1.0);
    }
  }

  /// Reproduce el sonido de alarma según el tipo configurado
  Future<void> _playAlarmSound() async {
    if (_testMode) return; // No reproducir en test
    try {
      if (_alarmSound.type == SoundType.system) {
        // Usar RingtoneManager de Android si assetPath es content:// URI
        if (_alarmSound.assetPath != null &&
            _alarmSound.assetPath!.startsWith('content://')) {
          try {
            const platform = MethodChannel('battery_guardian/ringtone');
            await platform.invokeMethod('playRingtone', {
              'uri': _alarmSound.assetPath,
              'loop': false, // loop manejado por Timer
            });
            return;
          } catch (_) {
            // Fallback si canal nativo falla
          }
        }
        // Fallback: SystemSound + beep generado
        await SystemSound.play(SystemSoundType.alert);
        await _playGeneratedBeep();
      } else if (_alarmSound.type == SoundType.asset &&
          _alarmSound.assetPath != null) {
        final assetPath = _alarmSound.assetPath!.replaceFirst('assets/', '');
        await _audioPlayer!.play(AssetSource(assetPath), volume: 1.0);
      } else if (_alarmSound.type == SoundType.custom &&
          _alarmSound.filePath != null) {
        await _audioPlayer!.play(
          DeviceFileSource(_alarmSound.filePath!),
          volume: 1.0,
        );
      }
    } catch (e) {
      debugPrint('Error reproduciendo alarma: $e');
    }
  }

  /// Genera un beep corto en memoria y lo reproduce como fallback
  Future<void> _playGeneratedBeep() async {
    try {
      const sampleRate = 44100;
      const durationMs = 600;
      const freq = 880.0; // tono agudo perceptible
      final totalSamples = (sampleRate * durationMs / 1000).round();

      final bytesPerSample = 2; // 16-bit PCM
      final dataSize = totalSamples * bytesPerSample;
      final totalSize = 44 + dataSize;
      final buffer = BytesBuilder();

      void writeString(String s) {
        buffer.add(s.codeUnits);
      }

      void writeUint32(int value) {
        final b = ByteData(4)..setUint32(0, value, Endian.little);
        buffer.add(b.buffer.asUint8List());
      }

      void writeUint16(int value) {
        final b = ByteData(2)..setUint16(0, value, Endian.little);
        buffer.add(b.buffer.asUint8List());
      }

      // RIFF header
      writeString('RIFF');
      writeUint32(totalSize - 8);
      writeString('WAVE');
      // fmt chunk
      writeString('fmt ');
      writeUint32(16); // PCM chunk size
      writeUint16(1); // audio format PCM
      writeUint16(1); // num channels
      writeUint32(sampleRate);
      writeUint32(sampleRate * bytesPerSample); // byte rate
      writeUint16(bytesPerSample); // block align
      writeUint16(16); // bits per sample
      // data chunk
      writeString('data');
      writeUint32(dataSize);

      final amplitude = 16000;
      for (int i = 0; i < totalSamples; i++) {
        final t = i / sampleRate;
        final sample = (math.sin(2 * math.pi * freq * t) * amplitude).round();
        writeUint16(sample & 0xFFFF);
      }

      final wavBytes = buffer.toBytes();
      await _audioPlayer?.play(BytesSource(wavBytes), volume: 1.0);
    } catch (_) {}
  }

  /// Detiene la alarma
  Future<void> stopAlarm() async {
    if (!_isAlarmActive) return;

    _isAlarmActive = false;
    _loopTimer?.cancel();
    _loopTimer = null;

    // Detener ringtone nativo si está sonando
    try {
      const platform = MethodChannel('battery_guardian/ringtone');
      await platform.invokeMethod('stopRingtone');
    } catch (_) {}

    if (_audioPlayer != null) {
      try {
        await _audioPlayer!.stop();
      } catch (e) {
        debugPrint('Error deteniendo alarma: $e');
      }
    }

    notifyListeners();
  }

  /// Posponer la alarma por X minutos
  Future<void> snoozeAlarm(int minutes, {Duration? overrideDuration}) async {
    // Establecer periodo de snooze y detener alarma si está activa
    final duration = overrideDuration ?? Duration(minutes: minutes);
    _snoozedUntil = DateTime.now().add(duration);
    _snoozeTimer?.cancel();
    _snoozeTimer = Timer(duration, () {
      _snoozedUntil = null;
      if (_alarmEnabled) {
        startAlarm();
      }
    });
    await stopAlarm();
    notifyListeners();
  }

  /// Libera recursos
  @override
  void dispose() {
    _loopTimer?.cancel();
    _snoozeTimer?.cancel();
    _audioPlayer?.dispose();
    super.dispose();
  }
}
