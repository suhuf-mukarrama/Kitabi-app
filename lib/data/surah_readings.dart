import '../core/arabic.dart';

/// سور مشهورة بوقت معين في الأسبوع أو اليوم، لتسجيل قراءتها.
/// التسجيل ده منفصل عن الورد اليومي (آيات اليوم) وعن تقدم الختمة:
/// قراءة سورة الكهف يوم الجمعة مثلًا ما تلخبطش مكان وقوفك في الختمة.
/// المختلف في فضله منبّه عليه صراحة في ملحوظته، فلا يُقدَّم الضعيف
/// على إنه ثابت.
class WeeklySurah {
  const WeeklySurah({
    required this.surah,
    required this.occasion,
    required this.note,
    this.weekday,
    this.disputed = false,
  });

  /// رقم السورة ١-١١٤.
  final int surah;

  /// المناسبة: «يوم الجمعة»، «ليلة الجمعة»، «قبل النوم»...
  final String occasion;

  /// فضلها ومصدره باختصار، مع التنبيه لو مختلف فيه.
  final String note;

  /// يوم المناسبة في الأسبوع (DateTime.friday مثلًا)، أو null لو يومية.
  final int? weekday;

  /// الفضل المشهور لها مختلف في ثبوته.
  final bool disputed;
}

const weeklySurahs = <WeeklySurah>[
  WeeklySurah(
    surah: 18,
    occasion: 'يوم الجمعة',
    weekday: DateTime.friday,
    note: '«من قرأ سورة الكهف في يوم الجمعة أضاء له من النور ما بين '
        'الجمعتين» رواه الحاكم والبيهقي وصححه الألباني، وحفظ أول عشر '
        'آيات منها عصمة من الدجال رواه مسلم.',
  ),
  WeeklySurah(
    surah: 44,
    occasion: 'ليلة الجمعة',
    weekday: DateTime.thursday,
    disputed: true,
    note: 'فضلها ليلة الجمعة مشهور، وحديث «من قرأ حم الدخان في ليلة '
        'الجمعة غفر له» رواه الترمذي وهو ضعيف عند كثير من أهل العلم، '
        'فقراءتها خير على كل حال من غير جزم بالفضل المخصوص.',
  ),
  WeeklySurah(
    surah: 67,
    occasion: 'قبل النوم',
    note: '«سورة من القرآن ثلاثون آية شفعت لرجل حتى غفر له، وهي: تبارك '
        'الذي بيده الملك» رواه أبو داود والترمذي وابن ماجه. مربوطة '
        'بأذكار النوم: تعليمها هناك يسجلها هنا والعكس.',
  ),
  WeeklySurah(
    surah: 32,
    occasion: 'فجر الجمعة',
    weekday: DateTime.friday,
    note: 'كان النبي ﷺ يقرأ في فجر الجمعة «الم تنزيل» السجدة و«هل أتى '
        'على الإنسان» رواه البخاري ومسلم.',
  ),
  WeeklySurah(
    surah: 76,
    occasion: 'فجر الجمعة',
    weekday: DateTime.friday,
    note: 'كان النبي ﷺ يقرأ في فجر الجمعة «الم تنزيل» السجدة و«هل أتى '
        'على الإنسان» رواه البخاري ومسلم.',
  ),
  WeeklySurah(
    surah: 36,
    occasion: 'في أي وقت',
    disputed: true,
    note: 'فضلها المشهور «قلب القرآن» حديثه ضعيف عند كثير من أهل '
        'العلم، وقراءتها خير على كل حال من غير جزم بالفضل المخصوص.',
  ),
  WeeklySurah(
    surah: 56,
    occasion: 'كل ليلة',
    disputed: true,
    note: 'فضلها المشهور في الغنى حديثه ضعيف عند كثير من أهل العلم، '
        'وقراءتها خير على كل حال من غير جزم بالفضل المخصوص.',
  ),
  WeeklySurah(
    surah: 2,
    occasion: 'في البيت',
    note: '«اقرؤوا سورة البقرة، فإن أخذها بركة وتركها حسرة، ولا '
        'تستطيعها البطلة» رواه مسلم.',
  ),
];

/// تاريخ مناسبة السورة: أقرب يوم مناسبة فات أو النهاردة، عشان
/// التسجيل يبقى على تاريخ القراءة الفعلي وما يتسجلش في المستقبل.
/// اليومية (من غير weekday) تاريخها النهاردة.
DateTime occasionDate(WeeklySurah w, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  if (w.weekday == null) return day;
  var diff = day.weekday - w.weekday!;
  if (diff < 0) diff += 7;
  return day.subtract(Duration(days: diff));
}

/// أسابيع الكهف المتتالية: كام جمعة ورا بعض اتسجلت فيها الكهف.
/// لو النهاردة الجمعة ولسه ما قرأتش، السلسلة ما تنكسرش لحد ما
/// اليوم يخلص، فبنبدأ العد من الجمعة اللي فاتت.
int kahfFridayStreak(Set<String> kahfDays, DateTime today) {
  var day = DateTime(today.year, today.month, today.day);
  // ارجع لأقرب جمعة فاتت أو النهاردة.
  while (day.weekday != DateTime.friday) {
    day = day.subtract(const Duration(days: 1));
  }
  if (!kahfDays.contains(dayKey(day))) {
    // جمعة النهاردة لسه ما اتسجلتش: ما تكسرش السلسلة، ابدأ من قبلها.
    // أما لو أقرب جمعة فاتت أصلًا ومش مسجلة فالسلسلة صفر.
    final isTodayFriday = today.weekday == DateTime.friday;
    if (!isTodayFriday) return 0;
    day = day.subtract(const Duration(days: 7));
  }
  var streak = 0;
  while (kahfDays.contains(dayKey(day))) {
    streak++;
    day = day.subtract(const Duration(days: 7));
  }
  return streak;
}
