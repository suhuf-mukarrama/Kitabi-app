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
                icon: Icons.mosque_outlined,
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
                icon: Icons.menu_book_outlined,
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
                icon: Icons.volunteer_activism_outlined,
                title: 'الصدقة',
                subtitle: 'تبرع يومي ومتابعة أثر عطائك',
                color: const Color(0xFF7A8B5A),
                status: sadaqahToday.isEmpty
                    ? 'لسه ما علمتش النهاردة'
                    : sadaqahToday.map((t) => sadaqahLabel(t).replaceAll(RegExp(r'[^\u0600-\u06FF ]'), '').trim()).join('، '),
                done: sadaqahToday.isNotEmpty,
                onTap: () =>
                    _open(_SadaqahCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                icon: Icons.nightlight_round_outlined,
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
                icon: Icons.wb_twilight_outlined,
                title: 'الأذكار',
                subtitle: 'أذكار الصباح والمساء وبعد الصلاة',
                color: const Color(0xFF9A7B2D),
                progress:
                    adhkarTotal == 0 ? 0 : adhkarDoneCount / adhkarTotal,
                status: '${arNum(adhkarDoneCount)} من ${arNum(adhkarTotal)}',
                done: adhkarDoneCount > 0,
                onTap: () =>
                    _open(_AdhkarCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                icon: Icons.touch_app_outlined,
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
                icon: Icons.savings_outlined,
                title: 'الزكاة',
                subtitle: 'حساب النصاب والمستحقين',
                color: const Color(0xFF8C7A3C),
                status: hawlLabel,
                done: state.zakatPayments.any((p) => p['day'] == key),
                onTap: () =>
                    _open(_ZakatCategoryScreen(state: state, hijri: _hijri)),
              ),
              _categoryCard(
                icon: Icons.explore_outlined,
                title: 'القبلة',
                subtitle: 'اتجاه الكعبة المشرفة بدقة',
                color: const Color(0xFF5C7A8A),
                status: 'من موقعك الحالي',
                onTap: () => _open(const QiblaScreen()),
              ),
            ];
            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book, size: 34, color: scheme.primary),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('كتابي',
                            style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: scheme.primary)),
                        Text('رفيقك اليومي للطاعة',
                            style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  margin: EdgeInsets.zero,
                  color: scheme.primaryContainer.withValues(alpha: 0.55),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('يوم ${weekdayNames[today.weekday]}',
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(children: [
                          Icon(Icons.calendar_month_outlined,
                              size: 18, color: scheme.primary),
                          const SizedBox(width: 6),
                          Text(
                              '${arNum(hijriDate.day)} ${hijriDate.monthName} ${arNum(hijriDate.year)}هـ',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary)),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                            'الموافق ${arNum(today.day)} ${gregorianMonthNames[today.month - 1]} ${arNum(today.year)}م',
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: 12),
                        _CalendarToggle(hijri: _hijri),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('أقسام اليوم',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('${arNum(8)} أقسام',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                  children: cards,
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8A6D3B), Color(0xFF6B5433)],
                    ),
                  ),
                  child: const Column(
                    children: [
                      Text('أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 6),
                      Text('سورة الرعد - 28',
                          style: TextStyle(color: Color(0xFFF1E8D8))),
                    ],
                  ),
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
    required IconData icon,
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
    return Card(
      margin: EdgeInsets.zero,
      color: done ? _goodGreenBg : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: done ? _goodGreenBorder : scheme.outlineVariant,
            width: done ? 1.6 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: done ? 0.22 : 0.16),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 29, color: accent),
              ),
              const SizedBox(height: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 19)),
              const SizedBox(height: 3),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              if (progress != null) ...[
                Row(children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: progress.clamp(0, 1).toDouble(),
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(3),
                      color: accent,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_left, size: 16),
                ]),
                const SizedBox(height: 5),
              ],
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: done ? _goodGreen : scheme.primaryContainer,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// مفتاح ميلادي/هجري المشترك بين الرئيسية وشاشات الفئات.
class _CalendarToggle extends StatelessWidget {
  const _CalendarToggle({required this.hijri});
  final ValueNotifier<bool> hijri;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: hijri,
      builder: (context, value, _) => SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('ميلادي')),
          ButtonSegment(value: true, label: Text('هجري')),
        ],
        selected: {value},
        onSelectionChanged: (s) => hijri.value = s.first,
        showSelectedIcon: false,
      ),
    );
  }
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
              _dayHeading(context, d, isToday,
                  hijri: hijri.value, done: done),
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
              _dayHeading(context, d, isToday,
                  hijri: hijri.value, done: done),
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
                    hijri: hijri.value,
                    bothDates: true,
                    done: fasting != null),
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
            title: Text(
                'صيام ${weekdayNames[d.weekday]} ${_bothDatesLabel(d)}',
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
                          color: count >= goal
                              ? _goodGreen
                              : scheme.tertiary,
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
