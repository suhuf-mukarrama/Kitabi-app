import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/core/qibla.dart';

void main() {
  group('اتجاه القبلة', () {
    test('القاهرة حوالي ١٣٦ درجة جنوب شرقي', () {
      expect(qiblaBearing(30.0444, 31.2357), closeTo(136.1, 0.5));
      expect(compassDirectionName(qiblaBearing(30.0444, 31.2357)),
          'الجنوب الشرقي');
    });
    test('الإسكندرية حوالي ١٣٥ درجة', () {
      expect(qiblaBearing(31.2001, 29.9187), closeTo(135.4, 0.5));
    });
    test('الرياض غرب الكعبة فالاتجاه جنوب غربي حوالي ٢٤٤', () {
      expect(qiblaBearing(24.7136, 46.6753), closeTo(243.8, 0.5));
    });
    test('القدس حوالي ١٥٧ درجة', () {
      expect(qiblaBearing(31.7683, 35.2137), closeTo(157.2, 0.5));
    });
    test('الدار البيضاء حوالي ٩٤ درجة شرقًا', () {
      expect(qiblaBearing(33.5731, -7.5898), closeTo(93.7, 0.5));
    });
    test('كل المدن درجاتها بين صفر و٣٦٠', () {
      for (final city in qiblaCities) {
        final b = qiblaBearing(city.lat, city.lng);
        expect(b, inInclusiveRange(0, 360), reason: city.name);
      }
    });
  });

  group('المسافة للكعبة', () {
    test('القاهرة حوالي ١٢٨٧ كم', () {
      expect(qiblaDistanceKm(30.0444, 31.2357), closeTo(1287, 15));
    });
    test('جدة قريبة حوالي ٦٥ كم', () {
      expect(qiblaDistanceKm(21.4858, 39.1925), closeTo(65, 10));
    });
  });
}
