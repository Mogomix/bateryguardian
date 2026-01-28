import 'package:flutter_test/flutter_test.dart';
import 'package:battery_guardian/services/notification_service.dart';

void main() {
  group('evaluateQuietHours', () {
    test('retorna false si está deshabilitado', () {
      expect(
        NotificationService.evaluateQuietHours(
          enabled: false,
          startHour: 22,
          endHour: 7,
          nowHour: 23,
        ),
        isFalse,
      );
    });

    test('rango simple dentro y fuera', () {
      // 9-12
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 9,
          endHour: 12,
          nowHour: 10,
        ),
        isTrue,
      );
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 9,
          endHour: 12,
          nowHour: 12,
        ),
        isFalse,
      );
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 9,
          endHour: 12,
          nowHour: 8,
        ),
        isFalse,
      );
    });

    test('rango cruzando medianoche dentro y fuera', () {
      // 22-7
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 22,
          endHour: 7,
          nowHour: 23,
        ),
        isTrue,
      ); // después de inicio
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 22,
          endHour: 7,
          nowHour: 2,
        ),
        isTrue,
      ); // antes de fin
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 22,
          endHour: 7,
          nowHour: 12,
        ),
        isFalse,
      ); // fuera del rango
    });

    test('rango inválido (start==end) retorna false', () {
      expect(
        NotificationService.evaluateQuietHours(
          enabled: true,
          startHour: 5,
          endHour: 5,
          nowHour: 5,
        ),
        isFalse,
      );
    });
  });
}
