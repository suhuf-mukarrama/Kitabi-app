import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// قاعدة بيانات المستخدم المحلية (SQLite) حسب التصميم المعتمد:
/// UUID وحذف ناعم وترحيلات مرقمة، جاهزة للمزامنة بعدين من غير إعادة بناء.
/// قاعدة المصحف المرجعية منفصلة وتدخل كحزمة بيانات عند الاستيراد الرسمي.
class AppDatabase {
  AppDatabase._(this.db);
  AppDatabase.forTest(this.db);
  final Database db;

  static const schemaVersion = 3;

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'kitabi_user.db'),
      version: schemaVersion,
      onCreate: (db, version) async {
        // قاعدة جديدة: كل الترحيلات بالترتيب لحد الإصدار الحالي.
        for (var v = 1; v <= version; v++) {
          for (final sql in _migrations[v] ?? const <String>[]) {
            await db.execute(sql);
          }
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (var v = oldVersion + 1; v <= newVersion; v++) {
          for (final sql in _migrations[v] ?? const <String>[]) {
            await db.execute(sql);
          }
        }
      },
    );
    return AppDatabase._(db);
  }

  /// ترحيلات مرقمة: كل إصدار جديد يضيف قائمة SQL هنا، ولا يعدل القديم.
  static const _migrations = <int, List<String>>{
    1: [
      '''
      CREATE TABLE profiles (
        id TEXT PRIMARY KEY,
        display_name TEXT,
        cloud_account_id TEXT,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      '''
      CREATE TABLE khatmas (
        id TEXT PRIMARY KEY,
        started_at TEXT NOT NULL,
        finished_at TEXT,
        progress_ayah INTEGER NOT NULL DEFAULT 0,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      '''
      CREATE TABLE reading_sessions (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        timezone TEXT,
        start_ayah INTEGER NOT NULL,
        end_ayah INTEGER NOT NULL,
        ayah_count INTEGER NOT NULL,
        source TEXT NOT NULL DEFAULT 'mushaf',
        khatma_id TEXT,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      'CREATE INDEX idx_sessions_day ON reading_sessions(day)',
      '''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        ayah INTEGER NOT NULL,
        note TEXT,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      '''
      CREATE TABLE prayer_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        prayer TEXT NOT NULL,
        status TEXT NOT NULL,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, prayer)
      )''',
      '''
      CREATE TABLE fasting_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL UNIQUE,
        reason TEXT NOT NULL,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      '''
      CREATE TABLE sadaqah_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        type TEXT NOT NULL,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, type)
      )''',
      '''
      CREATE TABLE zakat_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        amount REAL NOT NULL,
        kind TEXT NOT NULL DEFAULT 'mal',
        note TEXT,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )''',
      '''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT,
        updated_at TEXT NOT NULL
      )''',
    ],
    // الأذكار والتسبيح: جداول جديدة بس، ما تلمسش بيانات قديمة.
    // IF NOT EXISTS عشان أي قاعدة وصلت للإصدار ٢ من غير الجداول
    // (نسخة محلية وسيطة) تتصلح في الترحيل اللي بعده.
    2: [
      '''
      CREATE TABLE IF NOT EXISTS adhkar_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        period TEXT NOT NULL,
        dhikr_id TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, period, dhikr_id)
      )''',
      '''
      CREATE TABLE IF NOT EXISTS tasbih_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        dhikr TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, dhikr)
      )''',
    ],
    // تسجيل قراءة سور معينة (الكهف يوم الجمعة مثلًا)، منفصل عن
    // جلسات الورد اليومي والختمة.
    3: [
      // إصلاح ذاتي لو قاعدة عدت على الإصدار ٢ من غير جداوله.
      '''
      CREATE TABLE IF NOT EXISTS adhkar_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        period TEXT NOT NULL,
        dhikr_id TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, period, dhikr_id)
      )''',
      '''
      CREATE TABLE IF NOT EXISTS tasbih_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        dhikr TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, dhikr)
      )''',
      '''
      CREATE TABLE IF NOT EXISTS surah_reading_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,
        surah INTEGER NOT NULL,
        occasion TEXT,
        device_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        UNIQUE(day, surah)
      )''',
      'CREATE INDEX IF NOT EXISTS idx_surah_readings_day ON surah_reading_logs(day)',
    ],
  };
}
