import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/core/arabic.dart';
import 'package:kitabi/data/surah_readings.dart';

void main() {
  group('سور الأسبوع', () {
    test('الكهف والدخان والملك موجودة بمناسباتها', () {
      final bySurah = {for (final w in weeklySurahs) w.surah: w};
      expect(bySurah[18]?.occasion, 'يوم الجمعة');
      expect(bySurah[18]?.weekday, DateTime.friday);
      expect(bySurah[44]?.occasion, 'ليلة الجمعة');
      expect(bySurah[44]?.weekday, DateTime.thursday);
      expect(bySurah[67]?.occasion, 'قبل النوم');
    });

    test('كل سورة رقمها صحيح ولها فضل موثق، والمختلف منبه عليه', () {
      for (final w in weeklySurahs) {
        expect(w.surah, inInclusiveRange(1, 114));
        expect(w.note, isNotEmpty);
        if (w.disputed) {
          expect(w.note, contains('ضعيف'));
        }
      }
      // الدخان ويس والواقعة فضلها المخصوص مختلف فيه.
      final disputed =
          weeklySurahs.where((w) => w.disputed).map((w) => w.surah);
      expect(disputed, containsAll([44, 36, 56]));
    });

    test('تاريخ المناسبة أقرب يوم فات أو النهاردة، مش مستقبل', () {
      final kahf = weeklySurahs.firstWhere((w) => w.surah == 18);
      // الاثنين ٢٨ ديسمبر ٢٠٢٦: أقرب جمعة فاتت ٢٥ ديسمبر.
      expect(dayKey(occasionDate(kahf, DateTime(2026, 12, 28))), '2026-12-25');
      // الجمعة نفسها تاريخها النهاردة.
      expect(dayKey(occasionDate(kahf, DateTime(2026, 12, 25))), '2026-12-25');
      final dukhan = weeklySurahs.firstWhere((w) => w.surah == 44);
      // الجمعة: الدخان ليلة الجمعة كانت الخميس اللي فات.
      expect(
          dayKey(occasionDate(dukhan, DateTime(2026, 12, 25))), '2026-12-24');
      final mulk = weeklySurahs.firstWhere((w) => w.surah == 67);
      expect(dayKey(occasionDate(mulk, DateTime(2026, 12, 28))), '2026-12-28');
    });
  });

  group('أسابيع الكهف المتتالية', () {
    // جمعات ديسمبر ٢٠٢٦: ٤، ١١، ١٨، ٢٥.
    test('سلسلة متصلة لحد آخر جمعة', () {
      final days = {'2026-12-11', '2026-12-18', '2026-12-25'};
      expect(kahfFridayStreak(days, DateTime(2026, 12, 28)), 3);
    });

    test('جمعة فاتت من غير تسجيل تكسر السلسلة', () {
      final days = {'2026-12-11', '2026-12-25'};
      expect(kahfFridayStreak(days, DateTime(2026, 12, 28)), 1);
      expect(kahfFridayStreak({'2026-12-18'}, DateTime(2026, 12, 28)), 0);
    });

    test('جمعة النهاردة لسه ما اتقرأتش ما تكسرش السلسلة', () {
      final days = {'2026-12-11', '2026-12-18'};
      expect(kahfFridayStreak(days, DateTime(2026, 12, 25)), 2);
      expect(
          kahfFridayStreak({...days, '2026-12-25'}, DateTime(2026, 12, 25)), 3);
    });
  });
}
