import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/arabic.dart';
import '../core/ids.dart';
import '../core/reading_math.dart';
import '../models.dart';
import 'database.dart';

/// حالة التطبيق: تحمل سجلات المستخدم من SQLite وتبقيها في الذاكرة
/// (حجمها صغير)، وكل تعديل يكتب في القاعدة فورًا.
class AppState extends ChangeNotifier {
  AppState(this._db);
  final AppDatabase _db;
  Database get _d => _db.db;

  bool loaded = false;

  /// day -> prayer -> status
  final prayers = <String, Map<String, PrayerStatus>>{};

  /// day -> reason
  final fasting = <String, FastingReason>{};

  /// day -> set of sadaqah types
  final sadaqah = <String, Set<String>>{};

  /// day -> total ayahs read that day
  final ayahsByDay = <String, int>{};

  /// day -> last stopping ayah (global) recorded that day
  final stoppingByDay = <String, int>{};

  int khatmaProgress = 0;
  int? lastStoppingAyah;
  String? _khatmaId;

  /// day -> period (morning/evening) -> dhikr_id -> count
  final adhkar = <String, Map<String, Map<String, int>>>{};

  /// day -> dhikr -> count
  final tasbih = <String, Map<String, int>>{};

  /// day -> أرقام السور المسجل قراءتها في اليوم.
  /// منفصلة عن الورد اليومي والختمة: ما تزودش آيات اليوم ولا تحرك الوقوف.
  final surahReadings = <String, Set<int>>{};

  final settings = <String, String>{};
  final zakatPayments = <Map<String, Object?>>[];

  String get _now => DateTime.now().toIso8601String();

  Future<void> load() async {
    for (final r
        in await _d.query('prayer_logs', where: 'deleted_at IS NULL')) {
      final status = PrayerStatus.fromName(r['status'] as String?);
      if (status == null) continue;
      prayers.putIfAbsent(r['day'] as String, () => {})[r['prayer'] as String] =
          status;
    }
    for (final r
        in await _d.query('fasting_logs', where: 'deleted_at IS NULL')) {
      final reason = FastingReason.fromName(r['reason'] as String?);
      if (reason != null) fasting[r['day'] as String] = reason;
    }
    for (final r
        in await _d.query('sadaqah_logs', where: 'deleted_at IS NULL')) {
      sadaqah
          .putIfAbsent(r['day'] as String, () => {})
          .add(r['type'] as String);
    }
    for (final r in await _d.query('reading_sessions',
        where: 'deleted_at IS NULL', orderBy: 'created_at ASC')) {
      final day = r['day'] as String;
      ayahsByDay[day] = (ayahsByDay[day] ?? 0) + (r['ayah_count'] as int);
      stoppingByDay[day] = r['end_ayah'] as int;
    }
    final khatmas = await _d.query('khatmas',
        where: 'deleted_at IS NULL AND finished_at IS NULL',
        orderBy: 'started_at DESC',
        limit: 1);
    if (khatmas.isNotEmpty) {
      _khatmaId = khatmas.first['id'] as String;
      khatmaProgress = khatmas.first['progress_ayah'] as int;
    }
    final marks = await _d.query('bookmarks',
        where: "deleted_at IS NULL AND kind = 'stopping'",
        orderBy: 'updated_at DESC',
        limit: 1);
    if (marks.isNotEmpty) lastStoppingAyah = marks.first['ayah'] as int;
    for (final r
        in await _d.query('adhkar_logs', where: 'deleted_at IS NULL')) {
      adhkar.putIfAbsent(r['day'] as String, () => {}).putIfAbsent(
              r['period'] as String, () => {})[r['dhikr_id'] as String] =
          r['count'] as int;
    }
    for (final r
        in await _d.query('tasbih_logs', where: 'deleted_at IS NULL')) {
      tasbih.putIfAbsent(r['day'] as String, () => {})[r['dhikr'] as String] =
          r['count'] as int;
    }
    for (final r
        in await _d.query('surah_reading_logs', where: 'deleted_at IS NULL')) {
      surahReadings
          .putIfAbsent(r['day'] as String, () => {})
          .add(r['surah'] as int);
    }
    for (final r in await _d.query('settings')) {
      settings[r['key'] as String] = (r['value'] as String?) ?? '';
    }
    zakatPayments.addAll(await _d.query('zakat_logs',
        where: 'deleted_at IS NULL', orderBy: 'day DESC'));
    loaded = true;
    notifyListeners();
  }

  // ---- إعدادات ----
  String? setting(String key) => settings[key];
  bool boolSetting(String key, {bool fallback = false}) =>
      settings[key] == null ? fallback : settings[key] == '1';

  Future<void> setSetting(String key, String value) async {
    settings[key] = value;
    await _d.insert(
      'settings',
      {'key': key, 'value': value, 'updated_at': _now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  /// الضحى/القيام اختياريتان بمفتاح إظهار/إخفاء (مقفول افتراضيًا)،
  /// والمفتاح ظاهر في شاشة «الصلاة» نفسها وفي الإعدادات.
  bool get showDuha => boolSetting('show_duha');
  bool get showQiyam => boolSetting('show_qiyam');

  // ---- صلاة ----
  Future<void> setPrayer(
      String day, String prayer, PrayerStatus? status) async {
    if (status == null) {
      prayers[day]?.remove(prayer);
      await _d.update('prayer_logs', {'deleted_at': _now, 'updated_at': _now},
          where: 'day = ? AND prayer = ?', whereArgs: [day, prayer]);
    } else {
      prayers.putIfAbsent(day, () => {})[prayer] = status;
      await _d.insert(
        'prayer_logs',
        {
          'id': newUuid(),
          'day': day,
          'prayer': prayer,
          'status': status.name,
          'created_at': _now,
          'updated_at': _now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    notifyListeners();
  }

  // ---- صيام ----
  Future<void> setFasting(String day, FastingReason? reason) async {
    if (reason == null) {
      fasting.remove(day);
      await _d.update('fasting_logs', {'deleted_at': _now, 'updated_at': _now},
          where: 'day = ?', whereArgs: [day]);
    } else {
      fasting[day] = reason;
      await _d.insert(
        'fasting_logs',
        {
          'id': newUuid(),
          'day': day,
          'reason': reason.name,
          'created_at': _now,
          'updated_at': _now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    notifyListeners();
  }

  // ---- صدقة ----
  Future<void> toggleSadaqah(String day, String type) async {
    final set = sadaqah.putIfAbsent(day, () => {});
    if (set.contains(type)) {
      set.remove(type);
      await _d.update('sadaqah_logs', {'deleted_at': _now, 'updated_at': _now},
          where: 'day = ? AND type = ?', whereArgs: [day, type]);
    } else {
      set.add(type);
      await _d.insert(
        'sadaqah_logs',
        {
          'id': newUuid(),
          'day': day,
          'type': type,
          'created_at': _now,
          'updated_at': _now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    notifyListeners();
  }

  // ---- قراءة ووقوف ----
  /// تسجيل جلسة قراءة ووقوف عند آية: آيات اليوم تزيد بمجموع الجلسة،
  /// وتقدم الختمة يتحرك لقدام بس.
  Future<int> recordStopping({
    required int startAyah,
    required int endAyah,
  }) async {
    final today = dayKey(DateTime.now());
    final count = ReadingMath.sessionAyahCount(startAyah, endAyah);
    await _ensureKhatma();
    await _d.insert('reading_sessions', {
      'id': newUuid(),
      'day': today,
      'timezone': DateTime.now().timeZoneName,
      'start_ayah': startAyah,
      'end_ayah': endAyah,
      'ayah_count': count,
      'source': 'mushaf',
      'khatma_id': _khatmaId,
      'created_at': _now,
      'updated_at': _now,
    });
    ayahsByDay[today] = (ayahsByDay[today] ?? 0) + count;
    stoppingByDay[today] = endAyah;
    lastStoppingAyah = endAyah;

    final newProgress = ReadingMath.advanceKhatma(khatmaProgress, endAyah);
    if (newProgress != khatmaProgress) {
      khatmaProgress = newProgress;
      await _d.update(
        'khatmas',
        {
          'progress_ayah': khatmaProgress,
          'updated_at': _now,
          if (khatmaProgress >= 6236) 'finished_at': _now,
        },
        where: 'id = ?',
        whereArgs: [_khatmaId],
      );
      if (khatmaProgress >= 6236) _khatmaId = null; // ختمة جديدة تبدأ بعدين
    }

    await _d.update('bookmarks', {'deleted_at': _now, 'updated_at': _now},
        where: "kind = 'stopping' AND deleted_at IS NULL");
    await _d.insert('bookmarks', {
      'id': newUuid(),
      'kind': 'stopping',
      'ayah': endAyah,
      'created_at': _now,
      'updated_at': _now,
    });
    notifyListeners();
    return count;
  }

  Future<void> _ensureKhatma() async {
    if (_khatmaId != null) return;
    _khatmaId = newUuid();
    khatmaProgress = 0;
    await _d.insert('khatmas', {
      'id': _khatmaId,
      'started_at': _now,
      'progress_ayah': 0,
      'created_at': _now,
      'updated_at': _now,
    });
  }

  // ---- أذكار وتسبيح ----
  int adhkarCount(String day, String period, String dhikrId) =>
      adhkar[day]?[period]?[dhikrId] ?? 0;

  Future<void> setAdhkarCount(
      String day, String period, String dhikrId, int count) async {
    adhkar.putIfAbsent(day, () => {}).putIfAbsent(period, () => {})[dhikrId] =
        count;
    // سورة الملك مربوطة: إتمامها في أذكار النوم يسجل قراءتها في قسم
    // القرآن. تصفير العداد ما يمسحش تسجيل القراءة، القراءة حصلت خلاص.
    if (period == 'sleep' && dhikrId == 'mulk_sleep' && count >= 1) {
      await _writeSurahReading(day, 67, occasion: 'قبل النوم');
    }
    await _d.insert(
      'adhkar_logs',
      {
        'id': newUuid(),
        'day': day,
        'period': period,
        'dhikr_id': dhikrId,
        'count': count,
        'created_at': _now,
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  int tasbihCount(String day, String dhikr) => tasbih[day]?[dhikr] ?? 0;

  int tasbihTotal(String day) =>
      (tasbih[day] ?? const {}).values.fold(0, (a, b) => a + b);

  /// هدف التسبيح لكل ذكر (٣٣ افتراضيًا، يقدر يغيره من شاشة التسبيح).
  int get tasbihGoal => int.tryParse(setting('tasbih_goal') ?? '') ?? 33;

  Future<void> setTasbihCount(String day, String dhikr, int count) async {
    tasbih.putIfAbsent(day, () => {})[dhikr] = count;
    await _d.insert(
      'tasbih_logs',
      {
        'id': newUuid(),
        'day': day,
        'dhikr': dhikr,
        'count': count,
        'created_at': _now,
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyListeners();
  }

  // ---- تسجيل قراءة سور معينة ----
  bool isSurahRead(String day, int surah) =>
      surahReadings[day]?.contains(surah) ?? false;

  /// أيام تسجيل سورة معينة، لحساب الأسابيع المتتالية مثلًا.
  Set<String> surahReadingDays(int surah) => {
        for (final e in surahReadings.entries)
          if (e.value.contains(surah)) e.key,
      };

  Future<void> _writeSurahReading(String day, int surah,
      {String? occasion}) async {
    surahReadings.putIfAbsent(day, () => {}).add(surah);
    await _d.insert(
      'surah_reading_logs',
      {
        'id': newUuid(),
        'day': day,
        'surah': surah,
        'occasion': occasion,
        'created_at': _now,
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// تعليم/إلغاء قراءة سورة في يوم معين. الملك مربوطة بأذكار النوم
  /// في الاتجاهين. التسجيل ما يلمسش الورد اليومي ولا الختمة.
  Future<void> toggleSurahReading(String day, int surah,
      {String? occasion}) async {
    if (isSurahRead(day, surah)) {
      surahReadings[day]?.remove(surah);
      await _d.update(
          'surah_reading_logs', {'deleted_at': _now, 'updated_at': _now},
          where: 'day = ? AND surah = ?', whereArgs: [day, surah]);
      if (surah == 67 && adhkarCount(day, 'sleep', 'mulk_sleep') >= 1) {
        adhkar[day]?['sleep']?['mulk_sleep'] = 0;
        await _d.insert(
          'adhkar_logs',
          {
            'id': newUuid(),
            'day': day,
            'period': 'sleep',
            'dhikr_id': 'mulk_sleep',
            'count': 0,
            'created_at': _now,
            'updated_at': _now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    } else {
      await _writeSurahReading(day, surah, occasion: occasion);
      if (surah == 67 && adhkarCount(day, 'sleep', 'mulk_sleep') < 1) {
        adhkar
            .putIfAbsent(day, () => {})
            .putIfAbsent('sleep', () => {})['mulk_sleep'] = 1;
        await _d.insert(
          'adhkar_logs',
          {
            'id': newUuid(),
            'day': day,
            'period': 'sleep',
            'dhikr_id': 'mulk_sleep',
            'count': 1,
            'created_at': _now,
            'updated_at': _now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }
    notifyListeners();
  }

  // ---- زكاة ----
  Future<void> recordZakatPayment(double amount, {String kind = 'mal'}) async {
    final row = <String, Object?>{
      'id': newUuid(),
      'day': dayKey(DateTime.now()),
      'amount': amount,
      'kind': kind,
      'created_at': _now,
      'updated_at': _now,
    };
    await _d.insert('zakat_logs', row);
    zakatPayments.insert(0, row);
    notifyListeners();
  }
}
