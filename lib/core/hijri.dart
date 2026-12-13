/// تحويل هجري حسابي (tabular / civil) للعرض فقط.
///
/// ملحوظة موثقة: ده تقويم حسابي تقريبي، وممكن يفرق يوم عن تقويم
/// أم القرى أو رؤية الهلال. التاريخ الأساسي المخزن دايمًا ميلادي محلي،
/// والهجري يتحسب للعرض. لما نعتمد تقويم أم القرى نبدل الملف ده بس.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;

  static const monthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName => monthNames[month - 1];

  @override
  String toString() => '$day $monthName $year';
}

/// خوارزمية كويتية معروفة للتقويم الهجري الحسابي المدني.
HijriDate gregorianToHijri(DateTime date) {
  final y = date.year, m = date.month, d = date.day;
  final a = (14 - m) ~/ 12;
  final y2 = y + 4800 - a;
  final m2 = m + 12 * a - 3;
  final jdn = d +
      (153 * m2 + 2) ~/ 5 +
      365 * y2 +
      y2 ~/ 4 -
      y2 ~/ 100 +
      y2 ~/ 400 -
      32045;
  var l = jdn - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final hm = (24 * l) ~/ 709;
  final hd = l - (709 * hm) ~/ 24;
  final hy = 30 * n + j - 30;
  return HijriDate(hy, hm, hd);
}
