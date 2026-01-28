import 'package:flutter_test/flutter_test.dart';
import 'package:battery_guardian/services/alarm_service.dart';

void main() {
  test('Snooze reactiva alarma tras duración override', () async {
    final alarmService = AlarmService();
    await alarmService.initialize(testMode: true);
    await alarmService.setAlarmEnabled(true);

    await alarmService.startAlarm();
    expect(alarmService.isAlarmActive, isTrue);

    await alarmService.snoozeAlarm(
      5,
      overrideDuration: const Duration(milliseconds: 300),
    );
    expect(alarmService.isAlarmActive, isFalse);
    expect(alarmService.isSnoozed, isTrue);

    // Esperar a que expire snooze
    await Future.delayed(const Duration(milliseconds: 450));
    expect(alarmService.isSnoozed, isFalse);
    expect(alarmService.isAlarmActive, isTrue);
  });
}
