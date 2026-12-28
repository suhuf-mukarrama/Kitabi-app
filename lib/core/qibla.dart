import 'dart:math' as math;

/// حساب اتجاه القبلة والمسافة للكعبة على الجهاز، بمعادلات كروية،
/// من غير إنترنت ولا خدمات جوجل. إحداثيات الكعبة المشرفة المعروفة.
const kaabaLat = 21.422487;
const kaabaLng = 39.826206;

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;

/// اتجاه القبلة بالدرجات من الشمال الحقيقي (٠–٣٦٠، مع عقارب الساعة)
/// من نقطة (lat, lng) بالدرجات.
double qiblaBearing(double lat, double lng) {
  final phi1 = _rad(lat);
  final phi2 = _rad(kaabaLat);
  final dLambda = _rad(kaabaLng - lng);
  final y = math.sin(dLambda) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}

/// المسافة بالكيلومتر من نقطة (lat, lng) للكعبة (هافرساين).
double qiblaDistanceKm(double lat, double lng) {
  const earthKm = 6371.0;
  final dPhi = _rad(kaabaLat - lat);
  final dLambda = _rad(kaabaLng - lng);
  final a = math.sin(dPhi / 2) * math.sin(dPhi / 2) +
      math.cos(_rad(lat)) *
          math.cos(_rad(kaabaLat)) *
          math.sin(dLambda / 2) *
          math.sin(dLambda / 2);
  return earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// اسم الاتجاه التقريبي بالعربي لدرجة من الشمال.
String compassDirectionName(double bearing) {
  const names = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];
  final i = ((bearing % 360) / 45).round() % 8;
  return names[i];
}

/// مدينة بديلة للإدخال اليدوي لو إذن الموقع اترفض.
class QiblaCity {
  const QiblaCity(this.name, this.lat, this.lng);
  final String name;
  final double lat;
  final double lng;
}

/// مدن مصرية وعربية بإحداثيات تقريبية لمركز المدينة.
const qiblaCities = <QiblaCity>[
  QiblaCity('القاهرة', 30.0444, 31.2357),
  QiblaCity('الجيزة', 30.0131, 31.2089),
  QiblaCity('الإسكندرية', 31.2001, 29.9187),
  QiblaCity('المنصورة', 31.0409, 31.3785),
  QiblaCity('طنطا', 30.7865, 31.0004),
  QiblaCity('الزقازيق', 30.5877, 31.5020),
  QiblaCity('الإسماعيلية', 30.5965, 32.2715),
  QiblaCity('بورسعيد', 31.2653, 32.3019),
  QiblaCity('السويس', 29.9668, 32.5498),
  QiblaCity('الفيوم', 29.3084, 30.8428),
  QiblaCity('بني سويف', 29.0661, 31.0994),
  QiblaCity('المنيا', 28.1099, 30.7503),
  QiblaCity('أسيوط', 27.1809, 31.1837),
  QiblaCity('سوهاج', 26.5570, 31.6948),
  QiblaCity('قنا', 26.1642, 32.7267),
  QiblaCity('الأقصر', 25.6872, 32.6396),
  QiblaCity('أسوان', 24.0889, 32.8998),
  QiblaCity('الغردقة', 27.2579, 33.8116),
  QiblaCity('شرم الشيخ', 27.9158, 34.3300),
  QiblaCity('مكة المكرمة', 21.3891, 39.8579),
  QiblaCity('المدينة المنورة', 24.5247, 39.5692),
  QiblaCity('جدة', 21.4858, 39.1925),
  QiblaCity('الرياض', 24.7136, 46.6753),
  QiblaCity('القدس', 31.7683, 35.2137),
  QiblaCity('عمان', 31.9454, 35.9284),
  QiblaCity('دمشق', 33.5138, 36.2765),
  QiblaCity('بيروت', 33.8938, 35.5016),
  QiblaCity('بغداد', 33.3152, 44.3661),
  QiblaCity('الكويت', 29.3759, 47.9774),
  QiblaCity('الدوحة', 25.2854, 51.5310),
  QiblaCity('دبي', 25.2048, 55.2708),
  QiblaCity('مسقط', 23.5880, 58.3829),
  QiblaCity('صنعاء', 15.3694, 44.1910),
  QiblaCity('الخرطوم', 15.5007, 32.5599),
  QiblaCity('طرابلس', 32.8966, 13.1913),
  QiblaCity('تونس', 36.8065, 10.1815),
  QiblaCity('الجزائر', 36.7538, 3.0588),
  QiblaCity('الرباط', 34.0209, -6.8416),
  QiblaCity('الدار البيضاء', 33.5731, -7.5898),
  QiblaCity('نواكشوط', 18.0858, -15.9785),
];
