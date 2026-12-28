import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/data/adhkar.dart';

void main() {
  test('الأذكار اليومية صباح ومساء ونوم: معرّفات فريدة وعدد ومصدر لكل ذكر', () {
    for (final list in [morningAdhkar, eveningAdhkar, sleepAdhkar]) {
      expect(list.length, greaterThanOrEqualTo(10));
      expect(list.map((d) => d.id).toSet().length, list.length);
      for (final d in list) {
        expect(d.text.trim(), isNotEmpty, reason: d.id);
        expect(d.repeat, greaterThan(0), reason: d.id);
        expect(d.source.trim(), isNotEmpty, reason: d.id);
      }
    }
  });

  test('أذكار المناسبات: عناوين فريدة ونص ومصدر لكل ذكر', () {
    expect(occasionAdhkar.length, greaterThanOrEqualTo(15));
    expect(occasionAdhkar.map((o) => o.id).toSet().length,
        occasionAdhkar.length);
    final titles = occasionAdhkar.map((o) => o.title).join(' ');
    for (final word in ['الرعد', 'كسوف الشمس', 'خسوف القمر', 'المطر', 'الاستخارة']) {
      expect(titles, contains(word));
    }
    for (final o in occasionAdhkar) {
      expect(o.adhkar, isNotEmpty, reason: o.id);
      for (final d in o.adhkar) {
        expect(d.text.trim(), isNotEmpty, reason: d.id);
        expect(d.repeat, greaterThan(0), reason: d.id);
        expect(d.source.trim(), isNotEmpty, reason: d.id);
      }
    }
  });

  test('مواعيد الأذكار والقسم الافتراضي التقريبي بساعة الجهاز', () {
    expect(adhkarTiming['morning'], 'ميعادها بعد صلاة الفجر');
    expect(adhkarTiming['evening'], 'ميعادها بين العصر والمغرب');
    expect(adhkarTiming['sleep'], 'ميعادها قبل النوم');
    // من الفجر للظهر صباح، ومن العصر للمغرب مساء، وبالليل نوم.
    expect(defaultAdhkarPeriod(5), 'morning');
    expect(defaultAdhkarPeriod(11), 'morning');
    expect(defaultAdhkarPeriod(16), 'evening');
    expect(defaultAdhkarPeriod(18), 'evening');
    expect(defaultAdhkarPeriod(22), 'sleep');
    expect(defaultAdhkarPeriod(2), 'sleep');
  });

  test('أذكار التسبيح المعروفة موجودة', () {
    final labels = tasbihAdhkar.map((t) => t.$2).toList();
    expect(labels, containsAll(['سبحان الله', 'الحمد لله', 'الله أكبر', 'لا إله إلا الله']));
  });
}
