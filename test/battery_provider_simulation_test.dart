import 'package:flutter_test/flutter_test.dart';
import 'package:battery_guardian/providers/battery_provider.dart';
import 'package:battery_plus/battery_plus.dart';

void main() {
  test('simulateBatteryFull dispara callbacks de prueba', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final provider = BatteryProvider(testMode: true);
    bool alarmStarted = false;
    bool batteryFullNotified = false;
    provider.setTestCallbacks(
      onAlarmStarted: () => alarmStarted = true,
      onBatteryFullNotified: () => batteryFullNotified = true,
    );

    await provider.simulateBatteryFull();

    expect(alarmStarted, isTrue);
    expect(batteryFullNotified, isTrue);
    expect(provider.batteryLevel, 100);
    expect(provider.batteryState, BatteryState.charging);
  });
}
