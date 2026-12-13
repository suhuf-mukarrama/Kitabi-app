/// بيانات عينة مؤقتة للمصحف: الفاتحة وأول البقرة بس.
///
/// مهم: ده مش المصحف الكامل، والشرح اللي هنا صياغة تجريبية للعرض
/// وليست نص التفسير الميسر. النص الكامل ييجي من Tanzil والتفسير
/// الميسر من مصدره الرسمي بعد التحقق من الترخيص، بسكربت
/// tool/import_quran.md. ممنوع توليد أو اختراع نص قرآني أو تفسير.
class SampleAyah {
  const SampleAyah({
    required this.globalNumber,
    required this.surah,
    required this.surahName,
    required this.numberInSurah,
    required this.page,
    required this.juz,
    required this.text,
    required this.sampleSharh,
  });
  final int globalNumber;
  final int surah;
  final String surahName;
  final int numberInSurah;
  final int page;
  final int juz;
  final String text;
  final String sampleSharh;
}

const sampleAyahs = <SampleAyah>[
  SampleAyah(
      globalNumber: 1,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 1,
      page: 1,
      juz: 1,
      text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
      sampleSharh: 'أبدأ بسم الله مستعينًا به، الرحمن بعباده، الرحيم بهم.'),
  SampleAyah(
      globalNumber: 2,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 2,
      page: 1,
      juz: 1,
      text: 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ',
      sampleSharh: 'الثناء الكامل لله وحده، رب كل الخلق ومدبر أمرهم.'),
  SampleAyah(
      globalNumber: 3,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 3,
      page: 1,
      juz: 1,
      text: 'ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
      sampleSharh: 'واسع الرحمة بعباده في الدنيا والآخرة.'),
  SampleAyah(
      globalNumber: 4,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 4,
      page: 1,
      juz: 1,
      text: 'مَـٰلِكِ يَوْمِ ٱلدِّينِ',
      sampleSharh: 'هو وحده المتصرف في يوم الحساب والجزاء.'),
  SampleAyah(
      globalNumber: 5,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 5,
      page: 1,
      juz: 1,
      text: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
      sampleSharh: 'نخصك وحدك بالعبادة، ونطلب عونك وحدك.'),
  SampleAyah(
      globalNumber: 6,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 6,
      page: 1,
      juz: 1,
      text: 'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ',
      sampleSharh: 'دلنا وثبتنا على الطريق المستقيم، طريق الحق.'),
  SampleAyah(
      globalNumber: 7,
      surah: 1,
      surahName: 'الفاتحة',
      numberInSurah: 7,
      page: 1,
      juz: 1,
      text:
          'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
      sampleSharh:
          'طريق من أنعمت عليهم بالهداية، لا طريق من غضبت عليهم ولا الضالين عن الحق.'),
  SampleAyah(
      globalNumber: 8,
      surah: 2,
      surahName: 'البقرة',
      numberInSurah: 1,
      page: 2,
      juz: 1,
      text: 'الٓمٓ',
      sampleSharh: 'حروف مقطعة، الله أعلم بمراده بها.'),
  SampleAyah(
      globalNumber: 9,
      surah: 2,
      surahName: 'البقرة',
      numberInSurah: 2,
      page: 2,
      juz: 1,
      text: 'ذَٰلِكَ ٱلْكِتَٰبُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًۭى لِّلْمُتَّقِينَ',
      sampleSharh: 'هذا القرآن لا شك أنه من عند الله، هداية للمتقين.'),
  SampleAyah(
      globalNumber: 10,
      surah: 2,
      surahName: 'البقرة',
      numberInSurah: 3,
      page: 2,
      juz: 1,
      text:
          'ٱلَّذِينَ يُؤْمِنُونَ بِٱلْغَيْبِ وَيُقِيمُونَ ٱلصَّلَوٰةَ وَمِمَّا رَزَقْنَٰهُمْ يُنفِقُونَ',
      sampleSharh:
          'يصدقون بما غاب عنهم، ويقيمون الصلاة، وينفقون مما رزقهم الله.'),
  SampleAyah(
      globalNumber: 11,
      surah: 2,
      surahName: 'البقرة',
      numberInSurah: 4,
      page: 2,
      juz: 1,
      text:
          'وَٱلَّذِينَ يُؤْمِنُونَ بِمَآ أُنزِلَ إِلَيْكَ وَمَآ أُنزِلَ مِن قَبْلِكَ وَبِٱلْأٓخِرَةِ هُمْ يُوقِنُونَ',
      sampleSharh:
          'يؤمنون بالقرآن وبما أنزل على الأنبياء قبلك، ويوقنون بالآخرة.'),
  SampleAyah(
      globalNumber: 12,
      surah: 2,
      surahName: 'البقرة',
      numberInSurah: 5,
      page: 2,
      juz: 1,
      text:
          'أُو۟لَٰٓئِكَ عَلَىٰ هُدًۭى مِّن رَّبِّهِمْ ۖ وَأُو۟لَٰٓئِكَ هُمُ ٱلْمُفْلِحُونَ',
      sampleSharh: 'أولئك على هداية من ربهم، وهم الفائزون.'),
];

SampleAyah? ayahByGlobal(int global) {
  for (final a in sampleAyahs) {
    if (a.globalNumber == global) return a;
  }
  return null;
}

String ayahLabel(int global) {
  final a = ayahByGlobal(global);
  if (a == null) return 'آية رقم $global';
  return '${a.surahName} ${a.numberInSurah}';
}
