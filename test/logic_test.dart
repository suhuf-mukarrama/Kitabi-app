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

  group('الهجري أم القرى', () {
    // تواريخ مؤكدة من تقويم أم القرى الرسمي (ummulqura.org.sa).
    test('٢٨ ديسمبر ٢٠٢٦ = ١٩ رجب ١٤٤٨', () {
      final h = gregorianToHijri(DateTime(2026, 12, 28));
      expect((h.year, h.month, h.day), (1448, 7, 19));
    });
    test('١٣ ديسمبر ٢٠٢٦ = ٤ رجب ١٤٤٨', () {
      final h = gregorianToHijri(DateTime(2026, 12, 13));
      expect((h.year, h.month, h.day), (1448, 7, 4));
    });
    test('أول رمضان ١٤٤٥ و١٤٤٦ و١٤٤٧ و١٤٤٨', () {
      expect(
        gregorianToHijri(DateTime(2024, 3, 11)).toString(),
        '1 رمضان 1445',
      );
      expect(
        gregorianToHijri(DateTime(2025, 3, 1)).toString(),
        '1 رمضان 1446',
      );
      expect(
        gregorianToHijri(DateTime(2026, 2, 18)).toString(),
        '1 رمضان 1447',
      );
      expect(
        gregorianToHijri(DateTime(2027, 2, 8)).toString(),
        '1 رمضان 1448',
      );
    });
    test('أول محرم ١٤٤٨ وأول شوال ١٤٤٥', () {
      expect(
        gregorianToHijri(DateTime(2026, 6, 16)).toString(),
        '1 محرم 1448',
      );
      expect(
        gregorianToHijri(DateTime(2024, 4, 10)).toString(),
        '1 شوال 1445',
      );
    });
    test('حدود نطاق الجدول ١٣٥٦–١٥٠٠هـ', () {
      expect(
        gregorianToHijri(DateTime(1937, 3, 14)).toString(),
        '1 محرم 1356',
      );
      expect(
        gregorianToHijri(DateTime(2077, 11, 16)).toString(),
        '30 ذو الحجة 1500',
      );
    });
    test('بره النطاق بديل حسابي تقريبي من غير ما يقع', () {
      final before = gregorianToHijri(DateTime(1900, 1, 1));
      expect((before.year, before.month, before.day), (1317, 8, 28));
      final after = gregorianToHijri(DateTime(2100, 1, 1));
      expect((after.year, after.month, after.day), (1523, 10, 19));
    });
  });

  group('الصيام', () {
    test('صيام التطوع موجود وبيتحفظ ويرجع باسمه', () {
      expect(FastingReason.values, contains(FastingReason.tatawwu));
      expect(FastingReason.tatawwu.label, 'تطوع');
      expect(FastingReason.fromName('tatawwu'), FastingReason.tatawwu);
    });
  });

  group('الضحى والقيام الاختيارية', () {
    test('مقفولة افتراضيًا: الخمسة بس', () {
      expect(visiblePrayers(showDuha: false, showQiyam: false),
          obligatoryPrayers);
    });
    test('القيام قبل الفجر والضحى بعده', () {
      expect(
        visiblePrayers(showDuha: true, showQiyam: true),
        ['qiyam', 'fajr', 'duha', 'dhuhr', 'asr', 'maghrib', 'isha'],
      );
      expect(visiblePrayers(showDuha: true, showQiyam: false),
          ['fajr', 'duha', 'dhuhr', 'asr', 'maghrib', 'isha']);
      expect(visiblePrayers(showDuha: false, showQiyam: true),
          ['qiyam', 'fajr', 'dhuhr', 'asr', 'maghrib', 'isha']);
    });
    test('أسماؤهم موجودة واختيارية', () {
      expect(prayerLabels['duha'], 'الضحى');
      expect(prayerLabels['qiyam'], 'القيام');
      expect(isOptionalPrayer('duha'), isTrue);
      expect(isOptionalPrayer('fajr'), isFalse);
    });
  });

  group('أرقام عربية', () {
    test('تحويل وتجميع', () {
      expect(arNum(1448), '١٤٤٨');
      expect(arMoney(25000), '٢٥٬٠٠٠');
    });
  });
}
