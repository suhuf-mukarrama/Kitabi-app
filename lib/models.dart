import 'package:flutter/material.dart';

enum PrayerStatus {
  // الأعمال الحلوة المسجلة بالأخضر الجميل المتناسق مع البيج (طلب محمد)،
  // وخارج الوقت والمعذورة بألوانهما المميزة.
  jamaaSunnah('جماعة + سنة', '🕌⁺', Color(0xFF3E7C59)),
  jamaa('جماعة', '🕌', Color(0xFF5E9373)),
  aloneSunnah('مفرد + سنة', '🧍⁺', Color(0xFF6FA287)),
  alone('مفرد', '🧍', Color(0xFF8FB996)),
  late('خارج الوقت', '🕐', Color(0xFFB0524A)),
  excused('معذورة', '🌸', Color(0xFF9378A6));

  const PrayerStatus(this.label, this.icon, this.color);
  final String label;
  final String icon;
  final Color color;

  static PrayerStatus? fromName(String? n) {
    for (final s in values) {
      if (s.name == n) return s;
    }
    return null;
  }
}

const obligatoryPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// صلوات اختيارية يظهرها المستخدم من الإعدادات (مقفولة افتراضيًا).
/// جدول prayer_logs يستوعبها أصلًا: عمود prayer نص حر، فلا ترحيل.
const optionalPrayers = ['duha', 'qiyam'];

bool isOptionalPrayer(String prayer) => optionalPrayers.contains(prayer);

/// الصلوات الظاهرة بترتيب اليوم: القيام قبل الفجر، والضحى بعده.
List<String> visiblePrayers({required bool showDuha, required bool showQiyam}) {
  return [
    if (showQiyam) 'qiyam',
    'fajr',
    if (showDuha) 'duha',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];
}

const prayerLabels = {
  'fajr': 'الفجر',
  'dhuhr': 'الظهر',
  'asr': 'العصر',
  'maghrib': 'المغرب',
  'isha': 'العشاء',
  'duha': 'الضحى',
  'qiyam': 'القيام',
};

enum FastingReason {
  ramadan('فريضة رمضان'),
  sunnah('سنة'),
  tatawwu('تطوع'),
  qada('قضاء'),
  kaffarah('كفارة'),
  nazr('نذر');

  const FastingReason(this.label);
  final String label;

  static FastingReason? fromName(String? n) {
    for (final s in values) {
      if (s.name == n) return s;
    }
    return null;
  }
}

/// أنواع الصدقة كلها، مجمعة. من غير مبالغ، وأكتر من نوع في اليوم.
const sadaqahGroups = <String, List<(String, String)>>{
  'بمالك': [
    ('money', '💵 فلوس'),
    ('food', '🍞 إطعام'),
    ('clothes', '👕 لبس'),
    ('water', '💧 سقي ماء'),
    ('waqf', '🏠 صدقة جارية / وقف'),
    ('gift', '🎁 هدية'),
  ],
  'بمجهودك': [
    ('help', '🤝 مساعدة حد'),
    ('remove_harm', '🧹 إماطة أذى عن الطريق'),
    ('visit_sick', '🏥 زيارة مريض'),
    ('serve', '👵 خدمة كبير أو محتاج'),
    ('teach', '📚 تعليم حد حاجة'),
    ('reconcile', '🕊️ إصلاح بين اتنين'),
    ('animal', '🐾 رحمة بحيوان'),
  ],
  'بقلبك ولسانك': [
    ('smile', '😊 ابتسامة'),
    ('kind_word', '💬 كلمة طيبة'),
    ('dua', '🤲 دعاء بظهر الغيب'),
    ('kinship', '❤️ صلة رحم'),
    ('other', '✨ أخرى'),
  ],
};

String sadaqahLabel(String type) {
  for (final group in sadaqahGroups.values) {
    for (final (key, label) in group) {
      if (key == type) return label;
    }
  }
  return type;
}
