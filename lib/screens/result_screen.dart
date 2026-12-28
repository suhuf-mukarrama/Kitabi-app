import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../core/hijri.dart';
import '../core/zakat.dart';
import '../data/adhkar.dart';
import '../data/app_state.dart';
import '../data/surah_index.dart';
import '../data/surah_readings.dart';
import '../models.dart';
import 'prayer_rulings_screen.dart';
import 'qibla_screen.dart';

/// أخضر الأعمال الحلوة المسجلة: أخضر جميل هادئ يليق مع بيج الثيم
/// الورقي (طلب محمد ٢٨ ديسمبر ٢٠٢٦)، يظهر في الكروت وصفوف الأيام
/// أول ما العمل يتسجل، زي يوم الصيام لما يتعلم صائم.
const _goodGreen = Color(0xFF3E7C59);
const _goodGreenBg = Color(0xFFE3EFE0);
const _goodGreenBorder = Color(0xFF7FA98C);

/// النتيجة: الشاشة متقسمة نصين بالطول، كل نص فيه ٤ كروت للفئات
/// الرئيسية — الصلاة، القرآن، الصدقة، الصيام، الأذكار، التسبيح،
/// الزكاة، القبلة — كل كارت أيقونة وعنوان بس، والدوس
/// عليه يفتح شاشة الفئة بأيام نازلة وصفوف/خانات التسجيل.
/// (توضيح محمد ٢٨ ديسمبر ٢٠٢٦: الكروت للفئات، مش للصلوات ولا للأيام.)
class ResultScreen extends StatefulWidget {
  const ResultScreen(
      {super.key, required this.state, required this.openMushaf});
  final AppState state;
  final VoidCallback openMushaf;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _hijri = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _hijri.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([state, _hijri]),
          builder: (context, _) {
            final today = DateTime.now();
            final key = dayKey(today);
            final hijriDate = gregorianToHijri(today);
            const fard = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
            final prayersDone =
                fard.where((p) => state.prayers[key]?[p] != null).length;
            final ayahsToday = state.ayahsByDay[key] ?? 0;
            int adhkarDone(String period, List<Dhikr> list) => list
                .where((d) => state.adhkarCount(key, period, d.id) >= d.repeat)
                .length;
            final adhkarTotal = morningAdhkar.length +
                eveningAdhkar.length +
                sleepAdhkar.length;
            final adhkarDoneCount = adhkarDone('morning', morningAdhkar) +
                adhkarDone('evening', eveningAdhkar) +
                adhkarDone('sleep', sleepAdhkar);
            final tasbihToday = state.tasbihTotal(key);
            final sadaqahToday = state.sadaqah[key] ?? const <String>{};
            final fastingToday = state.fasting[key];
            final hawl = state.setting('zakat_hawl_day');
            final hawlLabel = (hawl == null || hawl.isEmpty)
                ? 'حدد حولك'
                : 'الحول: ${_dateLabel(parseDayKey(hawl), hijri: _hijri.value)}';
            final cards = <Widget>[
              _categoryCard(
                art: _CategoryArt.mosque,
                title: 'الصلاة',
                subtitle: 'مواقيت اليوم وتتبع الفروض الخمسة',
                color: const Color(0xFF8A6D3B),
                progress: prayersDone / 5,
                status: '${arNum(prayersDone)} من ${arNum(5)}',
                done: prayersDone > 0,
                onTap: () =>
                    _open(_PrayerCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.sadaqah,
                title: 'الصدقة',
                subtitle: 'تبرع يومي ومتابعة أثر عطائك',
                color: const Color(0xFF7A8B5A),
                status: sadaqahToday.isEmpty
                    ? 'لسه ما علمتش النهاردة'
                    : sadaqahToday
                        .map((t) => sadaqahLabel(t)
                            .replaceAll(RegExp(r'[^\u0600-\u06FF ]'), '')
                            .trim())
                        .join('، '),
                done: sadaqahToday.isNotEmpty,
                onTap: () =>
                    _open(_SadaqahCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.quran,
                title: 'القرآن',
                subtitle: 'وردك اليومي ومتابعة الختمة',
                color: const Color(0xFF5F7A4D),
                progress: state.khatmaProgress / 6236,
                status: ayahsToday == 0
                    ? 'لسه ما قرأتش النهاردة'
                    : '${arNum(ayahsToday)} آية النهاردة',
                done: ayahsToday > 0,
                onTap: () => _open(_QuranCategoryScreen(
                    state: state,
                    hijri: _hijri,
                    openMushaf: widget.openMushaf)),
              ),
              _categoryCard(
                art: _CategoryArt.fasting,
                title: 'الصيام',
                subtitle: 'صيام الاثنين والخميس والأيام البيض',
                color: const Color(0xFF6B7C9C),
                status: fastingToday == null
                    ? 'غير صائم اليوم'
                    : 'صيام ${fastingToday.label}',
                done: fastingToday != null,
                onTap: () =>
                    _open(_FastingCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.adhkar,
                title: 'الأذكار',
                subtitle: 'أذكار الصباح والمساء وبعد الصلاة',
                color: const Color(0xFF9A7B2D),
                progress: adhkarTotal == 0 ? 0 : adhkarDoneCount / adhkarTotal,
                status: '${arNum(adhkarDoneCount)} من ${arNum(adhkarTotal)}',
                done: adhkarDoneCount > 0,
                onTap: () =>
                    _open(_AdhkarCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.zakat,
                title: 'الزكاة',
                subtitle: 'حساب النصاب والمستحقين',
                color: const Color(0xFF8C7A3C),
                status: hawlLabel,
                done: state.zakatPayments.any((p) => p['day'] == key),
                onTap: () =>
                    _open(_ZakatCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.tasbih,
                title: 'التسبيح',
                subtitle: 'عداد إلكتروني للذكر والتسبيح',
                color: const Color(0xFFA66A3F),
                progress: state.tasbihGoal == 0
                    ? 0
                    : (tasbihToday / state.tasbihGoal).clamp(0, 1).toDouble(),
                status: '${arNum(tasbihToday)} من ${arNum(state.tasbihGoal)}',
                done: tasbihToday > 0,
                onTap: () =>
                    _open(_TasbihCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                art: _CategoryArt.qibla,
                title: 'القبلة',
                subtitle: 'اتجاه الكعبة المشرفة بدقة',
                color: const Color(0xFF5C7A8A),
                status: 'من موقعك الحالي',
                onTap: () => _open(const QiblaScreen()),
              ),
            ];
            return Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  child: CustomPaint(
                      size: Size(120, 120), painter: _PatternPainter()),
                ),
                const Positioned(
                  top: 0,
                  right: 0,
                  child: CustomPaint(
                      size: Size(120, 120), painter: _PatternPainter()),
                ),
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const CustomPaint(
                            size: Size(58, 46), painter: _LogoPainter()),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('كتابي',
                                style: TextStyle(
                                    fontSize: 32,
                                    height: 1.1,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6B4A26))),
                            Text('رفيقك اليومي للطاعة',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: scheme.onSurfaceVariant)),
                          ],
                        ),
                        const Spacer(),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFF6B5433)
                                          .withValues(alpha: 0.12),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3)),
                                ],
                              ),
                              child: const Icon(
                                  Icons.notifications_none_outlined,
                                  color: Color(0xFF6B5433)),
                            ),
                            Positioned(
                              top: 2,
                              left: 4,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                    color: Color(0xFFC08A3E),
                                    shape: BoxShape.circle),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 184,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [Color(0xFFF8EAD0), Color(0xFFFFF8EC)],
                        ),
                        border: Border.all(color: const Color(0xFFEADFC8)),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF6B5433)
                                  .withValues(alpha: 0.08),
                              blurRadius: 14,
                              offset: const Offset(0, 5)),
                        ],
                      ),
                      child: Stack(
                        children: [
                          const Positioned(
                            left: 4,
                            bottom: 38,
                            child: CustomPaint(
                                size: Size(158, 118),
                                painter: _SkylinePainter()),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 20, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('يوم ${weekdayNames[today.weekday]}',
                                    style: const TextStyle(
                                        fontSize: 34,
                                        height: 1.05,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF4A3A22))),
                                const SizedBox(height: 4),
                                const CustomPaint(
                                    size: Size(110, 8),
                                    painter: _OrnamentPainter()),
                                const SizedBox(height: 7),
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                        color: const Color(0xFFF1E2C6),
                                        borderRadius: BorderRadius.circular(7)),
                                    child: const Icon(
                                        Icons.calendar_month_outlined,
                                        size: 17,
                                        color: Color(0xFF9A7B2D)),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                      '${arNum(hijriDate.day)} ${hijriDate.monthName} ${arNum(hijriDate.year)}هـ',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF8A6D3B))),
                                ]),
                                const SizedBox(height: 5),
                                Text(
                                    'الموافق ${arNum(today.day)} ${gregorianMonthNames[today.month - 1]} ${arNum(today.year)}م',
                                    style: TextStyle(
                                        fontSize: 14.5,
                                        color: scheme.onSurfaceVariant)),
                                const Spacer(),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: SizedBox(
                                      width: 196,
                                      child: _CalendarToggle(hijri: _hijri)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('أقسام اليوم',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF4A3A22))),
                            const SizedBox(height: 3),
                            Container(
                                width: 42,
                                height: 3,
                                decoration: BoxDecoration(
                                    color: const Color(0xFFC08A3E),
                                    borderRadius: BorderRadius.circular(2))),
                          ],
                        ),
                        const Spacer(),
                        const Icon(Icons.menu,
                            size: 19, color: Color(0xFF8A7A5C)),
                        const SizedBox(width: 5),
                        Text('${arNum(8)} أقسام',
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.84,
                      children: cards,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 102,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [Color(0xFF9A6B35), Color(0xFF6F4A24)],
                        ),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFF6B5433)
                                  .withValues(alpha: 0.22),
                              blurRadius: 14,
                              offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Stack(
                        children: [
                          const Positioned(
                            right: 0,
                            top: 0,
                            child: CustomPaint(
                                size: Size(130, 102),
                                painter: _PatternPainter(light: true)),
                          ),
                          const Positioned(
                            left: 10,
                            top: 12,
                            child: CustomPaint(
                                size: Size(92, 78),
                                painter: _VerseArtPainter()),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 74),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontFamily: 'AmiriQuran',
                                          color: Colors.white,
                                          fontSize: 25,
                                          height: 1.15,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 5),
                                  const CustomPaint(
                                      size: Size(120, 8),
                                      painter: _OrnamentPainter(light: true)),
                                  const SizedBox(height: 4),
                                  Text('سورة الرعد ${arNum(28)}',
                                      style: const TextStyle(
                                          color: Color(0xFFF1E8D8),
                                          fontSize: 13.5)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Widget _categoryCard({
    required _CategoryArt art,
    required String title,
    required String subtitle,
    required Color color,
    required String status,
    double? progress,
    bool done = false,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final accent = done ? _goodGreen : color;
    const pastel = {
      _CategoryArt.mosque: Color(0xFFF3E7CF),
      _CategoryArt.sadaqah: Color(0xFFE4EBD8),
      _CategoryArt.quran: Color(0xFFF6E7C8),
      _CategoryArt.fasting: Color(0xFFDCE8EF),
      _CategoryArt.adhkar: Color(0xFFF3DFC2),
      _CategoryArt.zakat: Color(0xFFF6E7C8),
      _CategoryArt.tasbih: Color(0xFFF6DFC9),
      _CategoryArt.qibla: Color(0xFFDCE8EF),
    };
    return Container(
      decoration: BoxDecoration(
        color: done ? _goodGreenBg : const Color(0xFFFFFDF8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: done ? _goodGreenBorder : const Color(0xFFEDE2CE),
            width: done ? 1.6 : 1),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF6B5433).withValues(alpha: 0.07),
              blurRadius: 12,
              offset: const Offset(0, 5)),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color:
                      done ? _goodGreen.withValues(alpha: 0.18) : pastel[art],
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: CustomPaint(
                  size: const Size(56, 56),
                  painter: _CategoryArtPainter(art, accent: accent),
                ),
              ),
              const SizedBox(height: 7),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Color(0xFF3E3222))),
              const SizedBox(height: 3),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: scheme.onSurfaceVariant)),
              const Spacer(),
              if (progress != null)
                Row(children: [
                  Text(status,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accent)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: progress.clamp(0, 1).toDouble(),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      color: accent,
                      backgroundColor: const Color(0xFFE9E0CF),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(Icons.chevron_left,
                          size: 18, color: scheme.onSurfaceVariant)),
                ])
              else
                Row(children: [
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: done ? _goodGreen : const Color(0xFFF3EDE0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: done
                                    ? Colors.white
                                    : scheme.onPrimaryContainer)),
                      ),
                    ),
                  ),
                  Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(Icons.chevron_left,
                          size: 18, color: scheme.onSurfaceVariant)),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// مفتاح ميلادي/هجري المشترك بين الرئيسية وشاشات الفئات، على شكل
/// حبة بيضاء والمختار بني زي الصورة التخيلية.
class _CalendarToggle extends StatelessWidget {
  const _CalendarToggle({required this.hijri});
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: hijri,
      builder: (context, value, _) => Container(
        width: 196,
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE7DCC4)),
        ),
        child: Row(
          children: [
            for (final option in [(true, 'هجري'), (false, 'ميلادي')])
              Expanded(
                child: InkWell(
                  onTap: () => hijri.value = option.$1,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == option.$1
                          ? const Color(0xFF9A6228)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(option.$2,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: value == option.$1
                                ? Colors.white
                                : const Color(0xFF6B5433))),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// أيقونات الفئات مرسومة بنفسنا CustomPaint تقريبًا لروح الصورة
/// التخيلية اللي محمد وافق عليها، من غير نسخ الصورة أو أي أصل منها.
enum _CategoryArt {
  mosque,
  sadaqah,
  quran,
  fasting,
  adhkar,
  zakat,
  tasbih,
  qibla
}

class _CategoryArtPainter extends CustomPainter {
  const _CategoryArtPainter(this.kind, {required this.accent});
  final _CategoryArt kind;
  final Color accent;

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, [double w = 2]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    const brown = Color(0xFF7A5A30);
    const gold = Color(0xFFC08A3E);
    const cream = Color(0xFFFFF6E3);
    switch (kind) {
      case _CategoryArt.mosque:
        // مئذنة وقبة وهلال.
        canvas.drawRect(const Rect.fromLTWH(10, 22, 7, 24), _fill(cream));
        canvas.drawRect(
            const Rect.fromLTWH(10, 22, 7, 24), _stroke(brown, 1.6));
        canvas.drawPath(
            Path()
              ..moveTo(8, 22)
              ..quadraticBezierTo(13.5, 8, 19, 22)
              ..close(),
            _fill(gold));
        canvas.drawRect(const Rect.fromLTWH(8, 28, 11, 3), _fill(gold));
        final dome = Path()
          ..moveTo(20, 38)
          ..quadraticBezierTo(22, 22, 34, 18)
          ..quadraticBezierTo(46, 22, 48, 38)
          ..close();
        canvas.drawPath(dome, _fill(const Color(0xFFB98A4E)));
        canvas.drawPath(dome, _stroke(brown, 1.6));
        canvas.drawRect(const Rect.fromLTWH(19, 38, 30, 9), _fill(cream));
        canvas.drawRect(
            const Rect.fromLTWH(19, 38, 30, 9), _stroke(brown, 1.6));
        canvas.drawPath(
            Path()
              ..moveTo(30, 47)
              ..relativeLineTo(0, -6)
              ..quadraticBezierTo(34, 37, 38, 41)
              ..relativeLineTo(0, 6),
            _stroke(brown, 1.8));
        _crescent(canvas, const Offset(42, 12), 6, gold);
        canvas.drawLine(
            const Offset(6, 48), const Offset(51, 48), _stroke(brown, 2));
      case _CategoryArt.sadaqah:
        // يد ممدودة وعملة وقلب وغصن.
        _leafBranch(canvas, const Offset(9, 42), const Color(0xFF8A9A6B));
        canvas.drawCircle(
            const Offset(34, 17), 10, _fill(const Color(0xFFE8B95C)));
        canvas.drawCircle(const Offset(34, 17), 10, _stroke(gold, 2));
        canvas.drawCircle(const Offset(34, 17), 5.5, _stroke(cream, 1.6));
        _heart(canvas, const Offset(47, 10), 6, const Color(0xFFC08A3E));
        final hand = Path()
          ..moveTo(14, 38)
          ..quadraticBezierTo(24, 30, 34, 32)
          ..lineTo(48, 29)
          ..quadraticBezierTo(52, 30, 49, 34)
          ..quadraticBezierTo(40, 42, 27, 43)
          ..lineTo(14, 43)
          ..close();
        canvas.drawPath(hand, _fill(const Color(0xFFF2D3AC)));
        canvas.drawPath(hand, _stroke(brown, 1.8));
        canvas.drawRect(const Rect.fromLTWH(8, 34, 7, 11), _fill(gold));
        canvas.drawRect(const Rect.fromLTWH(8, 34, 7, 11), _stroke(brown, 1.5));
      case _CategoryArt.quran:
        _openBook(canvas, const Rect.fromLTWH(8, 10, 40, 27),
            cover: const Color(0xFF8A6D3B));
        // كرسي المصحف.
        canvas.drawLine(
            const Offset(15, 38), const Offset(43, 50), _stroke(brown, 3.4));
        canvas.drawLine(
            const Offset(43, 38), const Offset(15, 50), _stroke(brown, 3.4));
        canvas.drawLine(
            const Offset(12, 37), const Offset(46, 37), _stroke(gold, 2.4));
      case _CategoryArt.fasting:
        _crescent(canvas, const Offset(20, 18), 12, gold);
        // نخلة.
        canvas.drawPath(
            Path()
              ..moveTo(43, 48)
              ..quadraticBezierTo(41, 34, 44, 24),
            _stroke(brown, 3));
        for (final end in [
          const Offset(31, 17),
          const Offset(37, 12),
          const Offset(46, 11),
          const Offset(53, 17),
          const Offset(52, 24),
        ]) {
          canvas.drawPath(
              Path()
                ..moveTo(44, 23)
                ..quadraticBezierTo(
                    (44 + end.dx) / 2, end.dy - 4, end.dx, end.dy),
              _stroke(const Color(0xFF6E8B5E), 2.2));
        }
        // قبة صغيرة تحت.
        final dome = Path()
          ..moveTo(12, 46)
          ..quadraticBezierTo(15, 34, 25, 32)
          ..quadraticBezierTo(35, 34, 38, 46)
          ..close();
        canvas.drawPath(dome, _fill(cream));
        canvas.drawPath(dome, _stroke(brown, 1.7));
        canvas.drawLine(
            const Offset(7, 48), const Offset(50, 48), _stroke(brown, 2));
      case _CategoryArt.adhkar:
        _beads(canvas, const Offset(28, 25), 19, gold, brown);
        canvas.drawPath(
            Path()
              ..moveTo(28, 44)
              ..lineTo(24, 52)
              ..moveTo(28, 44)
              ..lineTo(28, 53)
              ..moveTo(28, 44)
              ..lineTo(32, 52),
            _stroke(gold, 2.2));
      case _CategoryArt.zakat:
        // أكوام عملات ونبتة وسهم نمو.
        for (final x in [17.0, 36.0]) {
          for (var i = 0; i < 3; i++) {
            final y = 43.0 - i * 6;
            canvas.drawOval(
                Rect.fromCenter(center: Offset(x, y), width: 24, height: 9),
                _fill(const Color(0xFFE8B95C)));
            canvas.drawOval(
                Rect.fromCenter(center: Offset(x, y), width: 24, height: 9),
                _stroke(gold, 1.6));
          }
        }
        canvas.drawPath(
            Path()
              ..moveTo(27, 34)
              ..quadraticBezierTo(27, 24, 27, 17),
            _stroke(const Color(0xFF6E8B5E), 2.4));
        _leaf(canvas, const Offset(27, 20), -0.8, const Color(0xFF7FA36B));
        _leaf(canvas, const Offset(27, 16), 0.8, const Color(0xFF93B47E));
        canvas.drawPath(
            Path()
              ..moveTo(39, 20)
              ..lineTo(49, 10)
              ..moveTo(43, 10)
              ..lineTo(49, 10)
              ..lineTo(49, 16),
            _stroke(gold, 2.4));
      case _CategoryArt.tasbih:
        // عداد إلكتروني وسبحة حواليه.
        _beads(canvas, const Offset(31, 28), 21, gold, brown, partial: true);
        final body = RRect.fromRectAndRadius(
            const Rect.fromLTWH(12, 13, 27, 36), const Radius.circular(9));
        canvas.drawRRect(body, _fill(const Color(0xFFF2D3AC)));
        canvas.drawRRect(body, _stroke(brown, 2));
        final screen = RRect.fromRectAndRadius(
            const Rect.fromLTWH(17, 18, 17, 11), const Radius.circular(3));
        canvas.drawRRect(screen, _fill(const Color(0xFFDCE8D8)));
        canvas.drawRRect(screen, _stroke(brown, 1.4));
        canvas.drawCircle(const Offset(25.5, 39), 5, _fill(cream));
        canvas.drawCircle(const Offset(25.5, 39), 5, _stroke(brown, 1.6));
      case _CategoryArt.qibla:
        // بوصلة وكعبة ونجوم.
        canvas.drawCircle(const Offset(22, 29), 17, _fill(cream));
        canvas.drawCircle(const Offset(22, 29), 17, _stroke(brown, 2.2));
        canvas.drawCircle(const Offset(22, 29), 13, _stroke(gold, 1.2));
        canvas.drawPath(
            Path()
              ..moveTo(22, 15)
              ..lineTo(26, 29)
              ..lineTo(22, 43)
              ..lineTo(18, 29)
              ..close(),
            _fill(const Color(0xFF5C7A8A)));
        canvas.drawPath(
            Path()
              ..moveTo(22, 15)
              ..lineTo(26, 29)
              ..lineTo(22, 29)
              ..close(),
            _fill(const Color(0xFFC0392B)));
        canvas.drawCircle(const Offset(22, 29), 2.6, _fill(gold));
        // الكعبة مكعب.
        canvas.drawPath(
            Path()
              ..moveTo(39, 27)
              ..lineTo(47, 22)
              ..lineTo(54, 27)
              ..lineTo(46, 32)
              ..close(),
            _fill(const Color(0xFF3A342E)));
        canvas.drawRect(
            const Rect.fromLTWH(39, 27, 7, 17), _fill(const Color(0xFF2B2620)));
        canvas.drawRect(
            const Rect.fromLTWH(46, 32, 8, 12), _fill(const Color(0xFF4A4238)));
        canvas.drawRect(const Rect.fromLTWH(39, 31, 15, 4), _fill(gold));
        _star(canvas, const Offset(45, 11), 4, gold);
        _star(canvas, const Offset(12, 9), 3, gold);
    }
    if (accent == _goodGreen) {
      canvas.drawCircle(const Offset(49, 49), 7, _fill(_goodGreen));
      canvas.drawPath(
          Path()
            ..moveTo(45.5, 49)
            ..lineTo(48, 51.5)
            ..lineTo(52.5, 46),
          _stroke(Colors.white, 2));
    }
  }

  void _crescent(Canvas c, Offset center, double r, Color color) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: r))
      ..addOval(Rect.fromCircle(
          center: center + Offset(r * 0.45, -r * 0.25), radius: r * 0.82));
    path.fillType = PathFillType.evenOdd;
    c.drawPath(path, Paint()..color = color);
  }

  void _heart(Canvas c, Offset center, double s, Color color) {
    final p = Path()
      ..moveTo(center.dx, center.dy + s * 0.8)
      ..cubicTo(center.dx - s * 1.4, center.dy - s * 0.2, center.dx - s * 0.6,
          center.dy - s * 1.1, center.dx, center.dy - s * 0.35)
      ..cubicTo(center.dx + s * 0.6, center.dy - s * 1.1, center.dx + s * 1.4,
          center.dy - s * 0.2, center.dx, center.dy + s * 0.8);
    c.drawPath(p, _fill(color));
  }

  void _leaf(Canvas c, Offset base, double dir, Color color) {
    final p = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
          base.dx + 10 * dir, base.dy - 8, base.dx + 13 * dir, base.dy - 2)
      ..quadraticBezierTo(base.dx + 6 * dir, base.dy + 3, base.dx, base.dy);
    c.drawPath(p, _fill(color));
  }

  void _leafBranch(Canvas c, Offset base, Color color) {
    c.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(
              base.dx - 2, base.dy - 14, base.dx + 3, base.dy - 24),
        _stroke(color, 1.8));
    for (var i = 0; i < 4; i++) {
      _leaf(c, base + Offset(i.isEven ? -1 : 2, -5.0 - i * 5),
          i.isEven ? -0.7 : 0.7, color);
    }
  }

  void _openBook(Canvas c, Rect r, {required Color cover}) {
    final left = Path()
      ..moveTo(r.center.dx, r.top + 5)
      ..quadraticBezierTo(r.left + r.width * 0.25, r.top - 2, r.left, r.top + 3)
      ..lineTo(r.left, r.bottom)
      ..quadraticBezierTo(
          r.left + r.width * 0.25, r.bottom - 5, r.center.dx, r.bottom - 1)
      ..close();
    final right = Path()
      ..moveTo(r.center.dx, r.top + 5)
      ..quadraticBezierTo(
          r.right - r.width * 0.25, r.top - 2, r.right, r.top + 3)
      ..lineTo(r.right, r.bottom)
      ..quadraticBezierTo(
          r.right - r.width * 0.25, r.bottom - 5, r.center.dx, r.bottom - 1)
      ..close();
    c.drawPath(left, _fill(const Color(0xFFFFF6E3)));
    c.drawPath(right, _fill(const Color(0xFFFFFBF0)));
    c.drawPath(left, _stroke(cover, 2));
    c.drawPath(right, _stroke(cover, 2));
    c.drawLine(Offset(r.center.dx, r.top + 5),
        Offset(r.center.dx, r.bottom - 1), _stroke(cover, 1.6));
    for (var i = 0; i < 3; i++) {
      final y = r.top + 9 + i * 6.0;
      c.drawLine(Offset(r.left + 5, y), Offset(r.center.dx - 4, y + 2),
          _stroke(const Color(0xFFC9B48A), 1.4));
      c.drawLine(Offset(r.center.dx + 4, y + 2), Offset(r.right - 5, y),
          _stroke(const Color(0xFFC9B48A), 1.4));
    }
  }

  void _beads(Canvas c, Offset center, double radius, Color gold, Color brown,
      {bool partial = false}) {
    const count = 20;
    for (var i = 0; i < count; i++) {
      final t = i / count * 6.283185307;
      if (partial && i > 5 && i < 15) continue;
      final p = center + Offset(radius * math.cos(t), radius * math.sin(t));
      c.drawCircle(p, 3.1, _fill(i.isEven ? gold : const Color(0xFFE8C98F)));
      c.drawCircle(p, 3.1, _stroke(brown, 0.9));
    }
  }

  void _star(Canvas c, Offset center, double r, Color color) {
    c.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r * 0.3, center.dy - r * 0.3)
          ..lineTo(center.dx + r, center.dy)
          ..lineTo(center.dx + r * 0.3, center.dy + r * 0.3)
          ..lineTo(center.dx, center.dy + r)
          ..lineTo(center.dx - r * 0.3, center.dy + r * 0.3)
          ..lineTo(center.dx - r, center.dy)
          ..lineTo(center.dx - r * 0.3, center.dy - r * 0.3)
          ..close(),
        _fill(color));
  }

  @override
  bool shouldRepaint(_CategoryArtPainter old) =>
      old.kind != kind || old.accent != accent;
}

/// شعار كتاب مفتوح بني/ذهبي مع غصن، مرسوم بنفسنا.
class _LogoPainter extends CustomPainter {
  const _LogoPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const brown = Color(0xFF7A5A30);
    const gold = Color(0xFFC08A3E);
    const art = _CategoryArtPainter(_CategoryArt.quran, accent: brown);
    canvas.save();
    canvas.translate(2, 2);
    canvas.scale(0.95);
    art._openBook(canvas, const Rect.fromLTWH(2, 6, 48, 30), cover: brown);
    canvas.restore();
    // قاعدة الكتاب وغصن.
    canvas.drawPath(
        Path()
          ..moveTo(8, 40)
          ..quadraticBezierTo(29, 34, 50, 40)
          ..lineTo(44, 44)
          ..quadraticBezierTo(29, 39, 14, 44)
          ..close(),
        Paint()..color = gold);
    art._leafBranch(canvas, const Offset(52, 34), const Color(0xFF9AA87C));
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}

/// رسم مسجد وقبة ومآذن وهلال وقوس مزخرف في كارت اليوم.
class _SkylinePainter extends CustomPainter {
  const _SkylinePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFFC9A96B).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final faint = Paint()
      ..color = const Color(0xFFC9A96B).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    // قوس إسلامي ونقاط هلال.
    canvas.drawPath(
        Path()
          ..moveTo(12, 116)
          ..relativeLineTo(0, -72)
          ..quadraticBezierTo(14, 14, 58, 8)
          ..quadraticBezierTo(104, 14, 112, 52),
        faint);
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(Offset(104 + i * 6.0, 34 + i * i * 1.15), 1.5,
          Paint()..color = const Color(0xFFC9A96B));
    }
    void minaret(double x, double h) {
      canvas.drawRect(Rect.fromLTWH(x, 116 - h, 9, h), line);
      canvas.drawPath(
          Path()
            ..moveTo(x - 3, 116 - h)
            ..quadraticBezierTo(x + 4.5, 96 - h, x + 12, 116 - h),
          line);
      canvas.drawLine(
          Offset(x - 3, 116 - h + 16), Offset(x + 12, 116 - h + 16), line);
    }

    minaret(28, 72);
    minaret(112, 52);
    // القبة الكبيرة وقباب جانبية.
    for (final (cx, r, base) in [
      (76.0, 27.0, 116.0),
      (48.0, 15.0, 116.0),
      (104.0, 14.0, 116.0)
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(cx - r, base - 18)
            ..quadraticBezierTo(cx - r + 3, base - 18 - r, cx, base - 24 - r)
            ..quadraticBezierTo(cx + r - 3, base - 18 - r, cx + r, base - 18),
          line);
      canvas.drawRect(Rect.fromLTWH(cx - r, base - 18, r * 2, 18), line);
    }
    const art =
        _CategoryArtPainter(_CategoryArt.mosque, accent: Color(0xFFC9A96B));
    art._crescent(canvas, const Offset(76, 38), 6, const Color(0xFFC9A96B));
    art._leafBranch(canvas, const Offset(140, 112), const Color(0xFFB7BE96));
    canvas.drawLine(const Offset(8, 116), const Offset(150, 116), line);
  }

  @override
  bool shouldRepaint(_SkylinePainter old) => false;
}

/// زخرفة هندسية خفيفة في أركان الشاشة وشريط الآية.
class _PatternPainter extends CustomPainter {
  const _PatternPainter({this.light = false});
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (light ? Colors.white : const Color(0xFFC9A96B))
          .withValues(alpha: light ? 0.13 : 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var x = -20.0; x < size.width + 20; x += 24) {
      for (var y = -20.0; y < size.height + 20; y += 24) {
        canvas.drawPath(
            Path()
              ..moveTo(x, y - 11)
              ..lineTo(x + 11, y)
              ..lineTo(x, y + 11)
              ..lineTo(x - 11, y)
              ..close(),
            paint);
        canvas.drawCircle(Offset(x, y), 3.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => old.light != light;
}

/// فاصل زخرفي صغير: خط ومعين في النص.
class _OrnamentPainter extends CustomPainter {
  const _OrnamentPainter({this.light = false});
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final color = light ? const Color(0xFFF1E8D8) : const Color(0xFFC9A96B);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height / 2),
        Offset(size.width / 2 - 10, size.height / 2), paint);
    canvas.drawLine(Offset(size.width / 2 + 10, size.height / 2),
        Offset(size.width, size.height / 2), paint);
    canvas.drawPath(
        Path()
          ..moveTo(size.width / 2, 0)
          ..lineTo(size.width / 2 + 6, size.height / 2)
          ..lineTo(size.width / 2, size.height)
          ..lineTo(size.width / 2 - 6, size.height / 2)
          ..close(),
        Paint()..color = color);
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) => old.light != light;
}

/// سبحة وكتاب ذهبيان في شريط الآية.
class _VerseArtPainter extends CustomPainter {
  const _VerseArtPainter();
  @override
  void paint(Canvas canvas, Size size) {
    const gold = Color(0xFFE8C98F);
    const art = _CategoryArtPainter(_CategoryArt.adhkar, accent: gold);
    art._beads(canvas, const Offset(30, 30), 24, gold, gold);
    canvas.drawPath(
        Path()
          ..moveTo(30, 54)
          ..lineTo(25, 66)
          ..moveTo(30, 54)
          ..lineTo(30, 68)
          ..moveTo(30, 54)
          ..lineTo(35, 66),
        Paint()
          ..color = gold
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
    art._openBook(canvas, const Rect.fromLTWH(48, 48, 42, 24), cover: gold);
    art._leafBranch(canvas, const Offset(86, 46), const Color(0xFFD8C49A));
  }

  @override
  bool shouldRepaint(_VerseArtPainter old) => false;
}

String _dateLabel(DateTime d, {required bool hijri}) {
  if (hijri) {
    final h = gregorianToHijri(d);
    return '${arNum(h.day)} ${h.monthName} ${arNum(h.year)}';
  }
  return '${arNum(d.day)} ${gregorianMonthNames[d.month - 1]} ${arNum(d.year)}';
}

/// التاريخان الميلادي والهجري جنب بعض دائمًا (طلب محمد لقسم الصيام).
String _bothDatesLabel(DateTime d) =>
    '${_dateLabel(d, hijri: false)}م، ${_dateLabel(d, hijri: true)}هـ';

DateTime _dayAt(int index) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - index);
}

/// هيكل شاشة فئة: عنوانها ومفتاح التقويم وأيام نازلة بلا نهاية عملية،
/// كل يوم صف تسجيل تبنيه الفئة.
class _CategoryScreen extends StatelessWidget {
  const _CategoryScreen({
    required this.title,
    required this.state,
    required this.hijri,
    required this.header,
    required this.dayRow,
  });
  final String title;
  final AppState state;
  final ValueNotifier<bool> hijri;

  /// ترويسة ثابتة فوق الأيام (أسماء أعمدة مثلًا)، أو null.
  final Widget? header;
  final Widget Function(DateTime day, bool isToday) dayRow;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [_CalendarToggle(hijri: hijri), const SizedBox(width: 8)],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([state, hijri]),
        builder: (context, _) => Column(
          children: [
            if (header != null) header!,
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemBuilder: (context, i) => dayRow(_dayAt(i), i == 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// عنوان صف اليوم: اسم اليوم وتاريخه، وشارة «النهاردة» لليوم الحالي.
Widget _dayHeading(BuildContext context, DateTime d, bool isToday,
    {required bool hijri, bool bothDates = false, bool done = false}) {
  final scheme = Theme.of(context).colorScheme;
  return Row(
    children: [
      Expanded(
        child: bothDates
            // اسم اليوم في سطر، والتاريخان جنب بعض في سطر تحته.
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(weekdayNames[d.weekday]!,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(_bothDatesLabel(d),
                      style: TextStyle(
                          fontSize: 13.5, color: scheme.onSurfaceVariant)),
                ],
              )
            : Text(
                '${weekdayNames[d.weekday]} — ${_dateLabel(d, hijri: hijri)}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
      ),
      if (isToday)
        Chip(
          label: const Text('النهاردة'),
          visualDensity: VisualDensity.compact,
          backgroundColor: done ? _goodGreenBg : scheme.primaryContainer,
        ),
    ],
  );
}

Card _dayRowCard(BuildContext context, bool isToday, Widget child,
    {bool done = false}) {
  final scheme = Theme.of(context).colorScheme;
  return Card(
    margin: const EdgeInsets.only(bottom: 10),
    // اليوم اللي فيه عمل حلو مسجل يتحول أخضر هادئ متناسق مع البيج.
    color: done ? _goodGreenBg : null,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: done
            ? _goodGreenBorder
            : (isToday ? scheme.tertiary : scheme.outlineVariant),
        width: (isToday || done) ? 1.6 : 1,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: child,
    ),
  );
}

// ---------------- الصلاة ----------------

class _PrayerCategoryScreen extends StatelessWidget {
  const _PrayerCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    // إعادة بناء عند تغيير مفتاحي القيام/الضحى من الشاشة نفسها.
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final prayers =
        visiblePrayers(showDuha: state.showDuha, showQiyam: state.showQiyam);
    return _CategoryScreen(
      title: 'الصلاة',
      state: state,
      hijri: hijri,
      // مدخل «أحكام الصلاة» التعليمي، وأسماء الصلوات أعمدة ثابتة فوق الأيام.
      header: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const PrayerRulingsScreen()),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.school_outlined, size: 26),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('أحكام الصلاة',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 17)),
                            Text(
                                'دروس مبسطة: الصفوف والجماعة وسجود السهو وغيرها'),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 26),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // القيام والضحى اختياريتان: مفتاح إظهار/إخفاء ظاهر هنا
          // في شاشة الصلاة نفسها، مش في الإعدادات بس.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Card(
              margin: EdgeInsets.zero,
              child: Row(
                children: [
                  Expanded(
                    child: SwitchListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      title: const Text('القيام',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('اختياري'),
                      value: state.showQiyam,
                      onChanged: (v) =>
                          state.setSetting('show_qiyam', v ? '1' : '0'),
                    ),
                  ),
                  Expanded(
                    child: SwitchListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      title: const Text('الضحى',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('اختياري'),
                      value: state.showDuha,
                      onChanged: (v) =>
                          state.setSetting('show_duha', v ? '1' : '0'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 8, 26, 0),
            child: Row(
              children: [
                for (final p in prayers)
                  Expanded(
                    child: Text(
                      prayerLabels[p]!,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      dayRow: (d, isToday) {
        final key = dayKey(d);
        final done = (state.prayers[key] ?? const {}).isNotEmpty;
        return _dayRowCard(
          context,
          isToday,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dayHeading(context, d, isToday, hijri: hijri.value, done: done),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final p in prayers)
                    Expanded(child: _prayerCell(context, key, p)),
                ],
              ),
            ],
          ),
          done: done,
        );
      },
    );
  }

  /// خانة صلاة: أيقونة الحالة الملونة، أو دائرة فاضية تدعو للدوس.
  Widget _prayerCell(BuildContext context, String day, String prayer) {
    final status = state.prayers[day]?[prayer];
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () =>
          _pickPrayerStatus(context, state, day, prayer, hijri: hijri.value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: status == null ? null : status.color.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: status == null
            ? Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surface,
                  border: Border.all(color: scheme.outline, width: 1.6),
                ),
              )
            : Text(status.icon, style: const TextStyle(fontSize: 22)),
      ),
    );
  }
}

Future<void> _pickPrayerStatus(
    BuildContext context, AppState state, String day, String prayer,
    {required bool hijri}) async {
  final optional = isOptionalPrayer(prayer);
  final d = parseDayKey(day);
  final picked = await showModalBottomSheet<Object>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
                '${prayerLabels[prayer]} — ${weekdayNames[d.weekday]} ${_dateLabel(d, hijri: hijri)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          if (optional) ...[
            // الضحى والقيام نافلة: صليتها أو معذورة، من غير جماعة/سنة.
            ListTile(
              leading: const Text('✓', style: TextStyle(fontSize: 20)),
              title: const Text('صليتها'),
              onTap: () => Navigator.pop(context, PrayerStatus.alone),
            ),
            ListTile(
              leading: Text(PrayerStatus.excused.icon,
                  style: const TextStyle(fontSize: 20)),
              title: Text(PrayerStatus.excused.label),
              onTap: () => Navigator.pop(context, PrayerStatus.excused),
            ),
          ] else
            for (final s in PrayerStatus.values)
              ListTile(
                leading: Text(s.icon, style: const TextStyle(fontSize: 20)),
                title: Text(s.label),
                onTap: () => Navigator.pop(context, s),
              ),
          ListTile(
            leading: const Icon(Icons.clear),
            title: const Text('غير مسجلة'),
            onTap: () => Navigator.pop(context, 'clear'),
          ),
        ],
      ),
    ),
  );
  // الإلغاء بالسحب لتحت يرجع من غير تغيير: نفرق بينه وبين اختيار
  // «غير مسجلة» بأن الشيت يرجع قيمة مميزة عند الاختيار الصريح فقط.
  if (picked == null) return;
  await state.setPrayer(day, prayer, picked is PrayerStatus ? picked : null);
}

// ---------------- القرآن ----------------

class _QuranCategoryScreen extends StatelessWidget {
  const _QuranCategoryScreen(
      {required this.state, required this.hijri, required this.openMushaf});
  final AppState state;
  final ValueNotifier<bool> hijri;
  final VoidCallback openMushaf;

  @override
  Widget build(BuildContext context) {
    return _CategoryScreen(
      title: 'القرآن',
      state: state,
      hijri: hijri,
      header: _WeeklySurahsHeader(state: state, hijri: hijri),
      dayRow: (d, isToday) {
        final key = dayKey(d);
        final ayahs = state.ayahsByDay[key] ?? 0;
        final stopping = state.stoppingByDay[key];
        final readSurahs = (state.surahReadings[key] ?? const <int>{}).toList()
          ..sort();
        final done = ayahs > 0 || readSurahs.isNotEmpty;
        return _dayRowCard(
          context,
          isToday,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dayHeading(context, d, isToday, hijri: hijri.value, done: done),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.menu_book_outlined,
                      size: 24,
                      color: done
                          ? _goodGreen
                          : Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ayahs == 0
                              ? (isToday ? 'لسه ما قرأتش النهاردة' : 'ما قرأتش')
                              : 'قرأت ${arNum(ayahs)} آية',
                          style: const TextStyle(fontSize: 16),
                        ),
                        if (stopping != null)
                          Text('وقفت عند ${ayahLabel(stopping)}',
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (isToday)
                    FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        openMushaf();
                      },
                      child: Text(state.lastStoppingAyah == null
                          ? 'افتح المصحف'
                          : 'كمل من وقوفك'),
                    ),
                ],
              ),
              if (readSurahs.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final surah in readSurahs)
                      Chip(
                        avatar: const Icon(Icons.check,
                            size: 16, color: _goodGreen),
                        label: Text('سورة ${surahNames[surah - 1]}'),
                        backgroundColor: _goodGreenBg,
                        side: const BorderSide(color: _goodGreenBorder),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ],
          ),
          done: done,
        );
      },
    );
  }
}

/// سور الأسبوع: الكهف يوم الجمعة، الدخان ليلة الجمعة، الملك قبل
/// النوم، وغيرها المشهور. التعليم يسجل قراءتها بتاريخ مناسبتها،
/// منفصل عن الورد اليومي والختمة. وزر لتسجيل أي سورة بتاريخها.
class _WeeklySurahsHeader extends StatelessWidget {
  const _WeeklySurahsHeader({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: ExpansionTile(
        leading: Icon(Icons.calendar_month_outlined, color: scheme.primary),
        title: const Text('سور الأسبوع',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        subtitle: Text(_subtitle(today)),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'علّم على السورة لما تقرأها، وبتتسجل بتاريخ مناسبتها. '
              'التسجيل ده منفصل عن وردك اليومي وختمتك، فما يلخبطش '
              'مكان وقوفك.',
            ),
          ),
          for (final w in weeklySurahs) _weeklyRow(context, w, today),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: FilledButton.tonalIcon(
              onPressed: () =>
                  _pickAnySurah(context, state, hijri: hijri.value),
              icon: const Icon(Icons.add),
              label: const Text('سجل قراءة سورة تانية'),
            ),
          ),
        ],
      ),
    );
  }

  String _subtitle(DateTime today) {
    final key = dayKey(today);
    if (today.weekday == DateTime.friday) {
      return state.isSurahRead(key, 18)
          ? 'الكهف اتقرأت النهاردة ✓'
          : 'النهاردة الجمعة: سورة الكهف';
    }
    if (today.weekday == DateTime.thursday) {
      return state.isSurahRead(key, 44)
          ? 'الدخان اتقرأت الليلة ✓'
          : 'الليلة ليلة الجمعة: سورة الدخان';
    }
    return 'الكهف يوم الجمعة، والدخان ليلة الجمعة، والملك قبل النوم';
  }

  Widget _weeklyRow(BuildContext context, WeeklySurah w, DateTime today) {
    final date = occasionDate(w, today);
    final key = dayKey(date);
    final read = state.isSurahRead(key, w.surah);
    final scheme = Theme.of(context).colorScheme;
    return CheckboxListTile(
      value: read,
      tileColor: read ? _goodGreenBg : null,
      checkColor: Colors.white,
      activeColor: _goodGreen,
      onChanged: (_) =>
          state.toggleSurahReading(key, w.surah, occasion: w.occasion),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text('سورة ${surahNames[w.surah - 1]} — ${w.occasion}',
          style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            w.weekday == null
                ? 'تسجيل النهاردة'
                : 'تسجيل ${weekdayNames[date.weekday]} ${_dateLabel(date, hijri: hijri.value)}',
            style: TextStyle(color: scheme.primary, fontSize: 12),
          ),
          Text(w.note, style: const TextStyle(fontSize: 13, height: 1.6)),
          if (w.disputed)
            Text('تنبيه: الفضل المخصوص مختلف في ثبوته.',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: scheme.error)),
        ],
      ),
    );
  }
}

/// اختيار أي سورة من المصحف وتسجيل قراءتها بتاريخ يختاره المستخدم
/// (النهاردة افتراضيًا، ويقدر يرجع لتاريخ فات).
Future<void> _pickAnySurah(BuildContext context, AppState state,
    {required bool hijri}) async {
  var query = '';
  var date = DateTime.now();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) {
        final matches = [
          for (var i = 1; i <= 114; i++)
            if (query.isEmpty ||
                surahNames[i - 1].contains(query) ||
                '$i' == query)
              i,
        ];
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.8,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('سجل قراءة سورة',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 17)),
                      const SizedBox(height: 8),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'ابحث باسم السورة أو رقمها',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) => setSheetState(() => query = v.trim()),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.event),
                        title: const Text('تاريخ القراءة'),
                        subtitle: Text(
                            '${weekdayNames[date.weekday]} ${_dateLabel(date, hijri: hijri)}'),
                        trailing: const Icon(Icons.edit),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setSheetState(() => date = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedBuilder(
                    animation: state,
                    builder: (context, _) => ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, i) {
                        final surah = matches[i];
                        final key = dayKey(date);
                        final read = state.isSurahRead(key, surah);
                        return CheckboxListTile(
                          value: read,
                          tileColor: read ? _goodGreenBg : null,
                          checkColor: Colors.white,
                          activeColor: _goodGreen,
                          onChanged: (_) =>
                              state.toggleSurahReading(key, surah),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                              '${arNum(surah)}. سورة ${surahNames[surah - 1]}'),
                          subtitle:
                              Text('${arNum(surahAyahCounts[surah - 1])} آية'),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ---------------- الصدقة ----------------

class _SadaqahCategoryScreen extends StatelessWidget {
  const _SadaqahCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    return _CategoryScreen(
      title: 'الصدقة',
      state: state,
      hijri: hijri,
      header: null,
      dayRow: (d, isToday) {
        final key = dayKey(d);
        final types = state.sadaqah[key] ?? const <String>{};
        return _dayRowCard(
          context,
          isToday,
          InkWell(
            onTap: () =>
                _pickSadaqah(context, state, key, d, hijri: hijri.value),
            borderRadius: BorderRadius.circular(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dayHeading(context, d, isToday,
                    hijri: hijri.value, done: types.isNotEmpty),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.volunteer_activism_outlined,
                        size: 24,
                        color: types.isNotEmpty
                            ? _goodGreen
                            : Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        types.isEmpty
                            ? 'علّم على صدقة اليوم'
                            : types.map(sadaqahLabel).join('، '),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const Icon(Icons.add_circle_outline, size: 28),
                  ],
                ),
              ],
            ),
          ),
          done: types.isNotEmpty,
        );
      },
    );
  }
}

Future<void> _pickSadaqah(
    BuildContext context, AppState state, String day, DateTime d,
    {required bool hijri}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final selected = state.sadaqah[day] ?? const <String>{};
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    'صدقات ${weekdayNames[d.weekday]} ${_dateLabel(d, hijri: hijri)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const Text('علّم على اللي عملته، من غير مبالغ.'),
                for (final entry in sadaqahGroups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 6),
                    child: Text(entry.key,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (type, label) in entry.value)
                        FilterChip(
                          label: Text(label),
                          selected: selected.contains(type),
                          selectedColor: _goodGreenBg,
                          checkmarkColor: _goodGreen,
                          side: BorderSide(
                              color: selected.contains(type)
                                  ? _goodGreenBorder
                                  : Theme.of(context)
                                      .colorScheme
                                      .outlineVariant),
                          onSelected: (_) => state.toggleSadaqah(day, type),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
              ],
            ),
          );
        },
      ),
    ),
  );
}

// ---------------- الصيام ----------------

class _FastingCategoryScreen extends StatelessWidget {
  const _FastingCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    return _CategoryScreen(
      title: 'الصيام',
      state: state,
      hijri: hijri,
      header: null,
      dayRow: (d, isToday) {
        final key = dayKey(d);
        final fasting = state.fasting[key];
        return _dayRowCard(
          context,
          isToday,
          InkWell(
            onTap: () =>
                _pickFasting(context, state, key, d, hijri: hijri.value),
            borderRadius: BorderRadius.circular(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // التاريخان الميلادي والهجري ظاهرين دائمًا جنب بعض.
                _dayHeading(context, d, isToday,
                    hijri: hijri.value, bothDates: true, done: fasting != null),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                        fasting == null
                            ? Icons.nightlight_round_outlined
                            : Icons.nightlight_round,
                        size: 24,
                        color: fasting != null
                            ? _goodGreen
                            : Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        fasting == null ? 'ما صمتش' : 'صيام ${fasting.label}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const Icon(Icons.edit_outlined, size: 24),
                  ],
                ),
              ],
            ),
          ),
          done: fasting != null,
        );
      },
    );
  }
}

Future<void> _pickFasting(
    BuildContext context, AppState state, String day, DateTime d,
    {required bool hijri}) async {
  final picked = await showModalBottomSheet<Object>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text('صيام ${weekdayNames[d.weekday]} ${_bothDatesLabel(d)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final r in FastingReason.values)
            ListTile(
              title: Text(r.label),
              onTap: () => Navigator.pop(context, r),
            ),
          ListTile(
            leading: const Icon(Icons.clear),
            title: const Text('ما صمتش'),
            onTap: () => Navigator.pop(context, 'clear'),
          ),
        ],
      ),
    ),
  );
  if (picked == null) return;
  await state.setFasting(day, picked is FastingReason ? picked : null);
}

// ---------------- الزكاة ----------------

class _ZakatCategoryScreen extends StatelessWidget {
  const _ZakatCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الزكاة'),
        actions: [_CalendarToggle(hijri: hijri), const SizedBox(width: 8)],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([state, hijri]),
        builder: (context, _) => _ZakatBody(state: state, hijri: hijri.value),
      ),
    );
  }
}

/// حاسبة الزكاة + الحول + سجل الإخراج. الأرقام على الجهاز بس.
class _ZakatBody extends StatefulWidget {
  const _ZakatBody({required this.state, required this.hijri});
  final AppState state;
  final bool hijri;

  @override
  State<_ZakatBody> createState() => _ZakatBodyState();
}

class _ZakatBodyState extends State<_ZakatBody> {
  final _controllers = <String, TextEditingController>{};

  static const _fields = <(String, String)>[
    ('zakat_cash', 'فلوس ومدخرات (جنيه)'),
    ('zakat_gold_grams', 'دهب (جرام)'),
    ('zakat_gold_price', 'سعر جرام الدهب النهاردة (جنيه)'),
    ('zakat_trade', 'بضاعة تجارة (جنيه)'),
    ('zakat_owed', 'ديون ليك عند الناس (جنيه)'),
    ('zakat_debts', 'ديون عليك تخصمها (جنيه)'),
  ];

  @override
  void initState() {
    super.initState();
    for (final (key, _) in _fields) {
      _controllers[key] =
          TextEditingController(text: widget.state.setting(key) ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(String key) =>
      double.tryParse(_controllers[key]!.text.replaceAll(',', '')) ?? 0;

  ZakatInput get _input => ZakatInput(
        cash: _v('zakat_cash'),
        goldGrams: _v('zakat_gold_grams'),
        goldPricePerGram: _v('zakat_gold_price'),
        tradeGoods: _v('zakat_trade'),
        owedToMe: _v('zakat_owed'),
        debtsOnMe: _v('zakat_debts'),
      );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final input = _input;
    final hawl = state.setting('zakat_hawl_day');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('حساب الزكاة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const Text('اكتب أرقامك، والحساب بيتم على جهازك بس.'),
        const SizedBox(height: 8),
        for (final (key, label) in _fields)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: TextField(
              controller: _controllers[key],
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: label,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) {
                state.setSetting(key, v);
                setState(() {});
              },
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إجمالي مالك الزكوي: ${arMoney(input.total)} جنيه'),
                Text('النصاب (٨٥ جرام دهب): ${arMoney(input.nisab)} جنيه'),
                const SizedBox(height: 8),
                if (input.goldPricePerGram <= 0)
                  const Text('دخل سعر جرام الدهب عشان نحسب النصاب.')
                else if (input.reachedNisab)
                  Text(
                    'الزكاة المستحقة ٢٫٥٪: ${arMoney(input.due)} جنيه',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                else
                  const Text('مالك لسه ما وصلش النصاب، فلا زكاة عليك دلوقتي.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.event),
          title: const Text('تاريخ الحول'),
          subtitle: Text(hawl == null || hawl.isEmpty
              ? 'لسه ما حددتهوش'
              : '${_dateLabel(parseDayKey(hawl), hijri: false)} — ${gregorianToHijri(parseDayKey(hawl))}'),
          trailing: const Icon(Icons.edit),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: hawl == null || hawl.isEmpty
                  ? DateTime.now()
                  : parseDayKey(hawl),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              await state.setSetting('zakat_hawl_day', dayKey(picked));
            }
          },
        ),
        if (input.due > 0)
          FilledButton.icon(
            onPressed: () async {
              await state.recordZakatPayment(input.due);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('اتسجل إخراج الزكاة، تقبل الله.')),
                );
              }
            },
            icon: const Icon(Icons.volunteer_activism),
            label: const Text('سجل إني أخرجتها'),
          ),
        if (state.zakatPayments.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 16, bottom: 4),
            child: Text('سجل الإخراج',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final p in state.zakatPayments)
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text('${arMoney((p['amount'] as num).toDouble())} جنيه'),
              subtitle: Text(_dateLabel(parseDayKey(p['day'] as String),
                  hijri: widget.hijri)),
            ),
        ],
      ],
    );
  }
}

// ---------------- الأذكار ----------------

/// الأذكار اليومية (صباح ومساء ونوم) تتعلم وتتحسب في تقدم اليوم،
/// وأذكار المناسبات قائمة بعناوين، الدوس يفتح الذكر لقراءته بعداد
/// اختياري من غير إلزام يومي.
class _AdhkarCategoryScreen extends StatefulWidget {
  const _AdhkarCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  State<_AdhkarCategoryScreen> createState() => _AdhkarCategoryScreenState();
}

class _AdhkarCategoryScreenState extends State<_AdhkarCategoryScreen> {
  // الافتراضي يراعي مواعيد الأذكار تقريبيًا بساعة الجهاز: الصباح
  // بعد الفجر، والمساء بين العصر والمغرب، وبالليل النوم. مواعيد
  // تقريبية لحد إضافة مواقيت صلاة حقيقية، والتبديل يدوي دائمًا.
  String _period = defaultAdhkarPeriod(DateTime.now().hour);

  static const _sections = <(String, String)>[
    ('morning', 'الصباح'),
    ('evening', 'المساء'),
    ('sleep', 'النوم'),
    ('occasions', 'مناسبات'),
  ];

  List<Dhikr> get _list => switch (_period) {
        'morning' => morningAdhkar,
        'evening' => eveningAdhkar,
        _ => sleepAdhkar,
      };

  String get _periodName => switch (_period) {
        'morning' => 'الصباح',
        'evening' => 'المساء',
        _ => 'النوم',
      };

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final today = dayKey(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأذكار'),
        actions: [
          _CalendarToggle(hijri: widget.hijri),
          const SizedBox(width: 8)
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    for (final (value, label) in _sections)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: _period == value,
                          onSelected: (_) => setState(() => _period = value),
                        ),
                      ),
                  ],
                ),
              ),
              if (_period == 'occasions')
                Expanded(child: _occasionsList(context))
              else
                Expanded(child: _dailyList(context, state, today)),
            ],
          );
        },
      ),
    );
  }

  Widget _dailyList(BuildContext context, AppState state, String today) {
    final done = _list
        .where((d) => state.adhkarCount(today, _period, d.id) >= d.repeat)
        .length;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        // تنبيه ميعاد المجموعة: الصباح بعد الفجر، والمساء بين
        // العصر والمغرب، والنوم قبل النوم.
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.schedule,
                  size: 20, color: scheme.onSecondaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'أذكار $_periodName ${adhkarTiming[_period]}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  done == _list.length
                      ? 'أتممت أذكار $_periodName ✓ تقبل الله'
                      : 'أتممت ${arNum(done)} من ${arNum(_list.length)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LinearProgressIndicator(
              value: _list.isEmpty ? 0 : done / _list.length,
              color: _goodGreen,
              backgroundColor: scheme.surfaceContainerHighest),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            itemCount: _list.length,
            itemBuilder: (context, i) => _dhikrCard(
              context,
              _list[i],
              count: state.adhkarCount(today, _period, _list[i].id),
              onIncrement: () => state.setAdhkarCount(
                  today,
                  _period,
                  _list[i].id,
                  state.adhkarCount(today, _period, _list[i].id) + 1),
              onReset: () =>
                  state.setAdhkarCount(today, _period, _list[i].id, 0),
            ),
          ),
        ),
      ],
    );
  }

  Widget _occasionsList(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      itemCount: occasionAdhkar.length,
      itemBuilder: (context, i) {
        final occasion = occasionAdhkar[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Text(occasion.icon, style: const TextStyle(fontSize: 26)),
            title: Text(occasion.title,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(occasion.adhkar.map((d) => d.title).join('، '),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _OccasionScreen(occasion: occasion),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// كارت ذكر واحد بنصه ومصدره وعداده.
Widget _dhikrCard(
  BuildContext context,
  Dhikr d, {
  required int count,
  required VoidCallback onIncrement,
  required VoidCallback onReset,
}) {
  final scheme = Theme.of(context).colorScheme;
  final done = count >= d.repeat;
  return Card(
    margin: const EdgeInsets.only(bottom: 10),
    color: done ? _goodGreenBg : null,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: done ? _goodGreenBorder : scheme.outlineVariant,
        width: done ? 1.6 : 1,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(d.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              if (done) const Icon(Icons.check_circle, color: _goodGreen),
            ],
          ),
          const SizedBox(height: 6),
          Text(d.text, style: const TextStyle(fontSize: 17, height: 1.7)),
          const SizedBox(height: 6),
          Text(d.source,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.tonal(
                onPressed: done ? null : onIncrement,
                child: Text(done
                    ? 'تم ✓'
                    : 'قولها (${arNum(count)} من ${arNum(d.repeat)})'),
              ),
              const SizedBox(width: 8),
              if (count > 0)
                TextButton(
                  onPressed: onReset,
                  child: const Text('ابدأ من الأول'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// شاشة مناسبة واحدة: أذكارها للقراءة بعداد اختياري لا يُحفظ ولا
/// يدخل تقدم اليوم، فلا إلزام يومي فيها.
class _OccasionScreen extends StatefulWidget {
  const _OccasionScreen({required this.occasion});
  final Occasion occasion;

  @override
  State<_OccasionScreen> createState() => _OccasionScreenState();
}

class _OccasionScreenState extends State<_OccasionScreen> {
  final _counts = <String, int>{};

  @override
  Widget build(BuildContext context) {
    final occasion = widget.occasion;
    return Scaffold(
      appBar: AppBar(title: Text(occasion.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          if (occasion.note != null)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(occasion.note!,
                    style: const TextStyle(fontSize: 16, height: 1.7)),
              ),
            ),
          for (final d in occasion.adhkar)
            _dhikrCard(
              context,
              d,
              count: _counts[d.id] ?? 0,
              onIncrement: () =>
                  setState(() => _counts[d.id] = (_counts[d.id] ?? 0) + 1),
              onReset: () => setState(() => _counts[d.id] = 0),
            ),
        ],
      ),
    );
  }
}

// ---------------- التسبيح ----------------

/// عداد تسبيح: اختار الذكر ودوس على الدائرة الكبيرة، والعدد بيتحفظ
/// لليوم. الهدف قابل للتغيير (٣٣ أو ١٠٠).
class _TasbihCategoryScreen extends StatefulWidget {
  const _TasbihCategoryScreen({required this.state, required this.hijri});
  final AppState state;
  final ValueNotifier<bool> hijri;

  @override
  State<_TasbihCategoryScreen> createState() => _TasbihCategoryScreenState();
}

class _TasbihCategoryScreenState extends State<_TasbihCategoryScreen> {
  String _dhikr = tasbihAdhkar.first.$1;

  String get _label => tasbihAdhkar.firstWhere((t) => t.$1 == _dhikr).$2;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final today = dayKey(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('التسبيح'),
        actions: [
          _CalendarToggle(hijri: widget.hijri),
          const SizedBox(width: 8)
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final count = state.tasbihCount(today, _dhikr);
          final goal = state.tasbihGoal;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (id, label) in tasbihAdhkar)
                    ChoiceChip(
                      label: Text(label),
                      selected: _dhikr == id,
                      onSelected: (_) => setState(() => _dhikr = id),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Center(
                child: InkWell(
                  onTap: () => state.setTasbihCount(today, _dhikr, count + 1),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: count >= goal
                          ? _goodGreenBg
                          : scheme.primaryContainer,
                      border: Border.all(
                          color: count >= goal ? _goodGreen : scheme.tertiary,
                          width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_label,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 22)),
                        const SizedBox(height: 8),
                        Text(arNum(count),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 52)),
                        Text('من ${arNum(goal)}',
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              LinearProgressIndicator(
                  value: goal == 0 ? 0 : (count / goal).clamp(0, 1),
                  color: _goodGreen,
                  backgroundColor: scheme.surfaceContainerHighest),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('الهدف: '),
                  for (final g in [33, 100])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(arNum(g)),
                        selected: goal == g,
                        onSelected: (_) =>
                            state.setSetting('tasbih_goal', '$g'),
                      ),
                    ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: count == 0
                        ? null
                        : () => state.setTasbihCount(today, _dhikr, 0),
                    child: const Text('صفّر الذكر ده'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'مجموع تسبيحك النهاردة: ${arNum(state.tasbihTotal(today))}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          );
        },
      ),
    );
  }
}
