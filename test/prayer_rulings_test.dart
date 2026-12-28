import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/data/prayer_rulings.dart';

void main() {
  group('أحكام الصلاة', () {
    test('دروس كاملة بمعرفات فريدة ونقاط وأدلة', () {
      expect(prayerLessons.length, greaterThanOrEqualTo(15));
      final ids = prayerLessons.map((l) => l.id).toSet();
      expect(ids.length, prayerLessons.length);
      for (final lesson in prayerLessons) {
        expect(lesson.title, isNotEmpty);
        expect(lesson.summary, isNotEmpty);
        expect(lesson.points.length, greaterThanOrEqualTo(5),
            reason: lesson.title);
        expect(lesson.evidence, isNotEmpty, reason: lesson.title);
        for (final point in lesson.points) {
          expect(point.trim(), isNotEmpty, reason: lesson.title);
        }
      }
    });

    test('الدروس المطلوبة موجودة', () {
      final ids = prayerLessons.map((l) => l.id).toSet();
      for (final id in [
        'conditions',
        'pillars',
        'wudu',
        'wudu_nullifiers',
        'congregation',
        'rows',
        'latecomer',
        'sahw',
        'jumuah',
        'janaza',
        'eid',
        'istisqa_kusuf',
        'travel',
        'sick',
        'times',
      ]) {
        expect(ids, contains(id), reason: id);
      }
    });

    test('درس الصفوف فيه البدء خلف الإمام ثم اليمين ثم اليسار', () {
      final rows = prayerLessons.firstWhere((l) => l.id == 'rows');
      final text = rows.points.join(' ');
      expect(text, contains('خلف الإمام'));
      expect(text, contains('لليمين'));
      expect(text, contains('لليسار'));
      expect(text, contains('سدوا الفرج'));
      expect(text, contains('يمين الإمام'));
      expect(text, contains('المرأة'));
      expect(text, contains('الصبي'));
    });
  });
}
