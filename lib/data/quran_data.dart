import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'quran_database.dart';
import 'surah_index.dart';

export 'surah_index.dart' show ayahLabel, surahNames, surahOfGlobal;

/// بيانات المصحف الكامل المرجعية (للقراءة فقط).
///
/// النص العثماني v1.1 من مشروع Tanzil (CC BY 3.0، نقل حرفي مع ذكر
/// المصدر https://tanzil.net)، والتفسير الميسر من مجمع الملك فهد
/// لطباعة المصحف الشريف عبر QuranEnc.com (arabic_moyassar إصدار
/// 1.0.0، يعاد نشره دون تعديل حسب شروط QuranEnc). الاستيراد
/// والتحقق في tool/import_quran.py، والتفاصيل في docs/data-sources.md.
class SurahInfo {
  const SurahInfo({
    required this.index,
    required this.name,
    required this.ayahCount,
    required this.startGlobal,
    required this.revelationType,
  });
  final int index;
  final String name;
  final int ayahCount;

  /// أول رقم عالمي في السورة (1-based).
  final int startGlobal;
  final String revelationType; // Meccan / Medinan
  bool get isMeccan => revelationType == 'Meccan';
}

class Ayah {
  const Ayah({
    required this.globalNumber,
    required this.surah,
    required this.numberInSurah,
    required this.page,
    required this.juz,
    required this.hizbQuarter,
    required this.sajdah,
    required this.text,
    required this.tafsir,
    required this.tafsirFootnotes,
  });
  final int globalNumber;
  final int surah;
  final int numberInSurah;
  final int page;
  final int juz;

  /// ربع الحزب (1-240).
  final int hizbQuarter;
  final bool sajdah;

  /// النص العثماني كما هو من Tanzil دون أي تغيير. أول آية في كل
  /// سورة (غير الفاتحة والتوبة) مسبوقة بالبسملة في نص المصدر.
  final String text;
  final String tafsir;
  final String tafsirFootnotes;

  String get label => ayahLabel(globalNumber);

  /// النص للعرض: البسملة تتعرض لوحدها فوق السورة، فتشال من أول
  /// آية في العرض بس (النص المخزن زي ما هو).
  String get displayText {
    if (numberInSurah == 1 && surah != 1 && surah != 9) {
      // أول أربع كلمات هي البسملة (في التين والقدر بشدة زيادة على
      // الباء في نص المصدر)، فتتشال من العرض وتظهر لوحدها فوق.
      final words = text.split(' ');
      if (words.length > 4 &&
          normalizeArabic(words.take(4).join(' ')) ==
              normalizeArabic('بسم الله الرحمن الرحيم')) {
        return words.skip(4).join(' ');
      }
    }
    return text;
  }
}

class QuranRepository {
  QuranRepository._(this.surahs, this.ayahs, this._pageStarts, this._juzStarts);

  final List<SurahInfo> surahs;
  final List<Ayah> ayahs;
  final List<int> _pageStarts; // global of first ayah per page
  final List<int> _juzStarts;

  static Future<QuranRepository>? _loading;

  static Future<QuranRepository> load() => _loading ??= _load();

  static Future<QuranRepository> _load() async {
    final results = await Future.wait([
      rootBundle.loadString('assets/quran/quran_uthmani.txt'),
      rootBundle.loadString('assets/quran/tafsir_muyassar.txt'),
      rootBundle.loadString('assets/quran/metadata.json'),
    ]);
    final repo = parse(results[0], results[1], results[2]);
    // قاعدة مرجعية منفصلة للقراءة فقط حسب تصميم قاعدة البيانات؛
    // تتبنى مرة واحدة من نفس الملفات وتفضل جاهزة لأي استعلامات بعدين.
    await QuranDatabase.ensurePopulated(repo);
    return repo;
  }

  /// تحليل ملفات المصدر وبناء الفهارس. دالة نقية عشان الاختبارات
  /// تتحقق من الأعداد من غير تشغيل التطبيق.
  static QuranRepository parse(
      String quranText, String tafsirText, String metadataJson) {
    final meta = jsonDecode(metadataJson) as Map<String, dynamic>;
    final surahRows = (meta['surahs'] as List).cast<Map<String, dynamic>>();
    final surahs = [
      for (final s in surahRows)
        SurahInfo(
          index: s['index'] as int,
          name: s['name'] as String,
          ayahCount: s['ayas'] as int,
          startGlobal: (s['start'] as int) + 1,
          revelationType: s['type'] as String,
        ),
    ];

    int globalOf(Map<String, dynamic> e) {
      final surah = surahs[(e['sura'] as int) - 1];
      return surah.startGlobal + (e['aya'] as int) - 1;
    }

    List<int> starts(String key) => [
          for (final e in (meta[key] as List).cast<Map<String, dynamic>>())
            globalOf(e),
        ];
    final pageStarts = starts('pages');
    final juzStarts = starts('juzs');
    final quarterStarts = starts('quarters');
    final sajdahGlobals = starts('sajdas').toSet();

    int bucket(List<int> startsList, int global) {
      var lo = 0, hi = startsList.length - 1;
      while (lo < hi) {
        final mid = (lo + hi + 1) ~/ 2;
        if (startsList[mid] <= global) {
          lo = mid;
        } else {
          hi = mid - 1;
        }
      }
      return lo + 1;
    }

    final tafsirByKey = <String, (String, String)>{};
    for (final line in tafsirText.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split('|');
      tafsirByKey['${parts[0]}:${parts[1]}'] =
          (parts[2], parts.length > 3 ? parts[3] : '');
    }

    final ayahs = <Ayah>[];
    for (final line in quranText.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final first = line.indexOf('|');
      final second = line.indexOf('|', first + 1);
      final surah = int.parse(line.substring(0, first));
      final number = int.parse(line.substring(first + 1, second));
      final text = line.substring(second + 1);
      final global = surahs[surah - 1].startGlobal + number - 1;
      final tafsir = tafsirByKey['$surah:$number'] ?? ('', '');
      ayahs.add(Ayah(
        globalNumber: global,
        surah: surah,
        numberInSurah: number,
        page: bucket(pageStarts, global),
        juz: bucket(juzStarts, global),
        hizbQuarter: bucket(quarterStarts, global),
        sajdah: sajdahGlobals.contains(global),
        text: text,
        tafsir: tafsir.$1,
        tafsirFootnotes: tafsir.$2,
      ));
    }
    ayahs.sort((a, b) => a.globalNumber.compareTo(b.globalNumber));
    return QuranRepository._(surahs, ayahs, pageStarts, juzStarts);
  }

  Ayah ayah(int global) => ayahs[global - 1];
  SurahInfo surah(int index) => surahs[index - 1];

  List<Ayah> pageAyahs(int page) =>
      ayahs.where((a) => a.page == page).toList(growable: false);

  int pageOfAyah(int global) => ayah(global).page;
  int juzStartGlobal(int juz) => _juzStarts[juz - 1];
  int pageStartGlobal(int page) => _pageStarts[page - 1];

  /// بحث في نص الآيات من غير تشكيل، ويرجع أول ٥٠ نتيجة.
  List<Ayah> search(String query, {int limit = 50}) {
    final q = normalizeArabic(query.trim());
    if (q.length < 2) return const [];
    final results = <Ayah>[];
    for (final a in ayahs) {
      if (normalizeArabic(a.text).contains(q)) {
        results.add(a);
        if (results.length >= limit) break;
      }
    }
    return results;
  }
}

/// تطبيع للبحث بس (النص المعروض ما بيتغيرش): شيل التشكيل والتطويل
/// وعلامات الوقف، وتوحيد الألف والياء والتاء المربوطة.
String normalizeArabic(String s) {
  final buf = StringBuffer();
  for (final rune in s.runes) {
    if (rune >= 0x064B && rune <= 0x0652) continue; // تنوين وحركات
    if (rune == 0x0670 || rune == 0x0640) continue; // ألف خنجرية وتطويل
    if (rune >= 0x06D6 && rune <= 0x06ED) continue; // علامات وقف وسجدة
    var ch = String.fromCharCode(rune);
    // الألف بتتشال خالص من الطرفين: الرسم العثماني بيكتبها خنجرية
    // أو محذوفة في مواضع (السمـٰوات) فتوحيدها مش كفاية للبحث.
    if ('اٱآأإ'.contains(ch)) continue;
    ch = switch (ch) {
      'ى' => 'ي',
      'ة' => 'ه',
      'ؤ' => 'و',
      'ئ' => 'ي',
      _ => ch,
    };
    buf.write(ch);
  }
  return buf.toString();
}
