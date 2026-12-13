import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'quran_data.dart';

/// قاعدة المصحف المرجعية المنفصلة (للقراءة فقط) حسب
/// docs/database-design.md: surahs وayahs برقم عالمي ثابت 1-6236
/// وpages وtafsir_editions وtafsir_entries. منفصلة تمامًا عن قاعدة
/// بيانات المستخدم، وتتبنى مرة واحدة من ملفات assets/quran المرخصة
/// (Tanzil + التفسير الميسر من QuranEnc) وتتحدث كحزمة مرقمة.
class QuranDatabase {
  static const _version = 1;

  static Future<void> ensurePopulated(QuranRepository repo) async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'mushaf_reference.db'),
      version: _version,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE surahs(
            id INTEGER PRIMARY KEY, name TEXT, ayah_count INTEGER,
            start_ayah INTEGER, revelation_type TEXT, start_page INTEGER)''');
        await db.execute('''
          CREATE TABLE ayahs(
            global_number INTEGER PRIMARY KEY, surah INTEGER,
            number_in_surah INTEGER, page INTEGER, juz INTEGER,
            hizb_quarter INTEGER, sajdah INTEGER, text TEXT)''');
        await db.execute('''
          CREATE TABLE pages(
            page INTEGER PRIMARY KEY, first_ayah INTEGER,
            last_ayah INTEGER)''');
        await db.execute('''
          CREATE TABLE tafsir_editions(
            id INTEGER PRIMARY KEY, name TEXT, publisher TEXT,
            source TEXT, license TEXT, version TEXT)''');
        await db.execute('''
          CREATE TABLE tafsir_entries(
            edition_id INTEGER, ayah INTEGER, text TEXT, footnotes TEXT,
            PRIMARY KEY(edition_id, ayah))''');
      },
    );
    try {
      final count = Sqflite.firstIntValue(
              await db.rawQuery('SELECT COUNT(*) FROM ayahs')) ??
          0;
      if (count == 6236) return;
      await db.transaction((txn) async {
        for (final table in [
          'surahs',
          'ayahs',
          'pages',
          'tafsir_editions',
          'tafsir_entries',
        ]) {
          await txn.delete(table);
        }
        final batch = txn.batch();
        for (final s in repo.surahs) {
          batch.insert('surahs', {
            'id': s.index,
            'name': s.name,
            'ayah_count': s.ayahCount,
            'start_ayah': s.startGlobal,
            'revelation_type': s.revelationType,
            'start_page': repo.pageOfAyah(s.startGlobal),
          });
        }
        for (var page = 1; page <= 604; page++) {
          final ayahs = repo.pageAyahs(page);
          batch.insert('pages', {
            'page': page,
            'first_ayah': ayahs.first.globalNumber,
            'last_ayah': ayahs.last.globalNumber,
          });
        }
        batch.insert('tafsir_editions', {
          'id': 1,
          'name': 'التفسير الميسر',
          'publisher': 'مجمع الملك فهد لطباعة المصحف الشريف',
          'source': 'QuranEnc.com (arabic_moyassar)',
          'license': 'يعاد نشره دون تعديل حسب شروط QuranEnc.com',
          'version': '1.0.0',
        });
        for (final a in repo.ayahs) {
          batch.insert('ayahs', {
            'global_number': a.globalNumber,
            'surah': a.surah,
            'number_in_surah': a.numberInSurah,
            'page': a.page,
            'juz': a.juz,
            'hizb_quarter': a.hizbQuarter,
            'sajdah': a.sajdah ? 1 : 0,
            'text': a.text,
          });
          batch.insert('tafsir_entries', {
            'edition_id': 1,
            'ayah': a.globalNumber,
            'text': a.tafsir,
            'footnotes': a.tafsirFootnotes,
          });
        }
        await batch.commit(noResult: true);
      });
    } finally {
      await db.close();
    }
  }
}
