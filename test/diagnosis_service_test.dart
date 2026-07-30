import 'package:flutter_test/flutter_test.dart';
import 'package:sigatoka_ai/services/diagnosis_service.dart';

void main() {
  group('DiagnosisService', () {
    test('traduce las tres etiquetas finales', () {
      expect(DiagnosisService.displayLabel('sano'), 'Hoja sana');
      expect(
        DiagnosisService.displayLabel('sigatoka_moderada'),
        'Sigatoka moderada',
      );
      expect(
        DiagnosisService.displayLabel('sigatoka_severa'),
        'Sigatoka severa',
      );
    });

    test('maneja etiquetas desconocidas', () {
      expect(
        DiagnosisService.displayLabel('otra_clase'),
        'Resultado desconocido',
      );
    });
  });
}
