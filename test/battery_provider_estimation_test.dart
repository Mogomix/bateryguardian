import 'package:flutter_test/flutter_test.dart';
import 'package:battery_guardian/providers/battery_provider.dart';
import 'package:battery_plus/battery_plus.dart';

void main() {
  test('Estimación de tiempo a 100% usando regresión lineal', () async {
    final provider = BatteryProvider(testMode: true);
    // Simular estado de carga
    provider.setBatteryStateForTest(BatteryState.charging, 50);

    final base = DateTime.now();
    // Tres muestras en 0, 5 y 10 minutos: niveles 50, 60, 70 => subida 20% en 10 min => 2%/min
    provider.debugAddChargeSample(base, 50);
    provider.debugAddChargeSample(base.add(const Duration(minutes: 5)), 60);
    provider.debugAddChargeSample(base.add(const Duration(minutes: 10)), 70);

    // Ajustar nivel actual a 70
    provider.setBatteryStateForTest(BatteryState.charging, 70);

    final estimation = provider.estimatedTimeToFull;
    expect(estimation, isNotNull);
    // (100 - 70) / 2 = 15 minutos
    expect(estimation!.inMinutes, 15);
  });
}
