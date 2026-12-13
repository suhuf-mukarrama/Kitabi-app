/// منطق حساب الآيات المعتمد:
/// آيات اليوم = مجموع جلسات اليوم، وإعادة القراءة تتحسب مجهودًا فعليًا.
/// تقدم الختمة منفصل ويتحرك لقدام بس.
class ReadingMath {
  /// عدد آيات جلسة من آية بداية لآية نهاية (بالرقم العالمي، شامل الطرفين).
  /// لو النهاية قبل البداية (إعادة قراءة ورا) تتحسب المسافة برضه.
  static int sessionAyahCount(int startGlobal, int endGlobal) =>
      (endGlobal - startGlobal).abs() + 1;

  /// تقدم الختمة الجديد: لقدام بس، عمره ما يرجع ورا.
  static int advanceKhatma(int currentProgress, int stoppedAtGlobal) =>
      stoppedAtGlobal > currentProgress ? stoppedAtGlobal : currentProgress;

  /// نسبة تقدم الختمة من ٦٢٣٦ آية.
  static double khatmaFraction(int progress) =>
      (progress / 6236).clamp(0.0, 1.0);
}
