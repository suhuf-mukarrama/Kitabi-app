import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/core/arabic.dart';
import 'package:kitabi/core/hijri.dart';
import 'package:kitabi/core/reading_math.dart';
import 'package:kitabi/core/zakat.dart';
import 'package:kitabi/models.dart';

void main() {
  group('حساب الآيات', () {
    test('جلسة شاملة الطرفين', () {
      expect(ReadingMath.sessionAyahCount(1, 7), 7);
      expect(ReadingMath.sessionAyahCount(8, 12), 5);
    });
    test('إعادة القراءة تتحسب', () {
      expect(ReadingMath.sessionAyahCount(12, 8), 5);
    });
    test('تقدم الختمة لقدام بس', () {
      expect(ReadingMath.advanceKhatma(100, 150), 150);
      expect(ReadingMath.advanceKhatma(150, 100), 150);
    });
  });

  group('الزكاة', () {
    test('نصاب ٨٥ جرام والمستحق ٢٫٥٪', () {
      const z = ZakatInput(cash: 1000000, goldPricePerGram: 6000);
      expect(z.nisab, 510000);
      expect(z.reachedNisab, isTrue);
      expect(z.due, 25000);
    });
    test('تحت النصاب لا زكاة', () {
      const z = ZakatInput(cash: 100000, goldPricePerGram: 6000);
      expect(z.reachedNisab, isFalse);
      expect(z.due, 0);
    });
    test('الدهب والديون في الحساب', () {
      const z = ZakatInput(
        cash: 200000,
        goldGrams: 50,
        goldPricePerGram: 6000,
        debtsOnMe: 50000,
      );
      expect(z.total, 450000);
      expect(z.reachedNisab, isFalse);
    });
  });

  group('الهجري الحسابي', () {
    test('أول رمضان ١٤٤٥', () {
      final h = gregorianToHijri(DateTime(2024, 3, 11));
      expect((h.year, h.month, h.day), (1445, 9, 1));
    });
    test('١٣ ديسمبر ٢٠٢٦ = ٣ رجب ١٤٤٨ حسابيًا', () {
      final h = gregorianToHijri(DateTime(2026, 12, 13));
      expect((h.year, h.month, h.day), (1448, 7, 3));
    });
  });

  group('الصيام', () {
    test('صيام التطوع موجود وبيتحفظ ويرجع باسمه', () {
      expect(FastingReason.values, contains(FastingReason.tatawwu));
      expect(FastingReason.tatawwu.label, 'تطوع');
      expect(FastingReason.fromName('tatawwu'), FastingReason.tatawwu);
    });
  });

  group('أرقام عربية', () {
    test('تحويل وتجميع', () {
      expect(arNum(1448), '١٤٤٨');
      expect(arMoney(25000), '٢٥٬٠٠٠');
    });
  });
}
