import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitabi/data/quran_data.dart';

/// تحقق آلي من المصحف الكامل المستورد: الأعداد والتسلسل والتفسير
/// لكل آية، من نفس ملفات assets اللي التطبيق بيقرأها.
void main() {
  late QuranRepository repo;

  setUpAll(() {
    repo = QuranRepository.parse(
      File('assets/quran/quran_uthmani.txt').readAsStringSync(),
      File('assets/quran/tafsir_muyassar.txt').readAsStringSync(),
      File('assets/quran/metadata.json').readAsStringSync(),
    );
  });

  test('114 سورة و6236 آية برقم عالمي متسلسل 1-6236', () {
    expect(repo.surahs.length, 114);
    expect(repo.ayahs.length, 6236);
    for (var i = 0; i < 6236; i++) {
      expect(repo.ayahs[i].globalNumber, i + 1);
      expect(repo.ayahs[i].text.trim(), isNotEmpty);
    }
    expect(repo.surahs.fold<int>(0, (sum, s) => sum + s.ayahCount), 6236);
  });

  test('604 صفحات و30 جزءًا وكل آية ليها صفحة وجزء', () {
    final pages = repo.ayahs.map((a) => a.page).toSet();
    expect(pages.length, 604);
    expect(pages.reduce((a, b) => a < b ? a : b), 1);
    expect(pages.reduce((a, b) => a > b ? a : b), 604);
    final juzs = repo.ayahs.map((a) => a.juz).toSet();
    expect(juzs.length, 30);
    for (var page = 1; page <= 604; page++) {
      expect(repo.pageAyahs(page), isNotEmpty, reason: 'صفحة $page فاضية');
    }
  });

  test('التفسير الميسر موجود لكل آية', () {
    for (final a in repo.ayahs) {
      expect(a.tafsir.trim(), isNotEmpty,
          reason: 'تفسير ناقص عند ${a.label}');
    }
  });

  test('حدود معروفة: الفاتحة والبقرة وآية الكرسي والناس', () {
    expect(repo.ayah(1).label, 'الفاتحة 1');
    expect(repo.ayah(8).label, 'البقرة 1');
    expect(repo.ayah(262).label, 'البقرة 255'); // آية الكرسي
    expect(repo.ayah(262).page, 42);
    expect(repo.ayah(6236).label, 'الناس 6');
    expect(repo.ayah(6236).page, 604);
    expect(repo.surah(2).ayahCount, 286);
    expect(repo.surah(9).name, 'التوبة');
  });

  test('البسملة تتشال من عرض أول آية إلا الفاتحة والتوبة', () {
    expect(repo.ayah(8).displayText, 'الٓمٓ');
    // التين والقدر: بسملة بشدة زيادة على الباء في نص المصدر.
    expect(repo.ayah(repo.surah(95).startGlobal).displayText,
        startsWith('وَٱلتِّينِ'));
    expect(repo.ayah(repo.surah(97).startGlobal).displayText,
        startsWith('إِنَّآ'));
    // التوبة من غير بسملة أصلًا.
    expect(repo.ayah(repo.surah(9).startGlobal).displayText,
        startsWith('بَرَآءَةٌ'));
  });

  test('بحث من غير تشكيل بيلاقي الآية', () {
    final results = repo.search('الله نور السماوات والارض');
    expect(results.map((a) => a.label), contains('النور 35'));
    expect(repo.search(''), isEmpty);
  });
}
