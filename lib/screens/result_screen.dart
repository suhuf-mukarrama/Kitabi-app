import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../core/hijri.dart';
import '../core/zakat.dart';
import '../data/app_state.dart';
import '../data/sample_quran.dart';
import '../models.dart';

/// النتيجة على طريقة QamarDeen: تبويبات وصفوف أيام نازلة من النهاردة،
/// ومفتاح ميلادي/هجري يبدل عرض التواريخ والبيانات واحدة.
class ResultScreen extends StatefulWidget {
  const ResultScreen(
      {super.key, required this.state, required this.openMushaf});
  final AppState state;
  final VoidCallback openMushaf;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this);
  bool hijri = false;

  DateTime _dayAt(int index) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - index);
  }

  String _dateLabel(DateTime d) {
    if (hijri) {
      final h = gregorianToHijri(d);
      return '${arNum(h.day)} ${h.monthName} ${arNum(h.year)}';
    }
    return '${arNum(d.day)} ${gregorianMonthNames[d.month - 1]} ${arNum(d.year)}';
  }

  Widget _dayCell(DateTime d) => SizedBox(
        width: 86,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(weekdayNames[d.weekday]!,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(_dateLabel(d), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('النتيجة'),
        actions: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('ميلادي')),
              ButtonSegment(value: true, label: Text('هجري')),
            ],
            selected: {hijri},
            onSelectionChanged: (s) => setState(() => hijri = s.first),
            showSelectedIcon: false,
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(text: 'الصلاة'),
            Tab(text: 'القرآن'),
            Tab(text: 'الصدقة'),
            Tab(text: 'الصيام'),
            Tab(text: 'الزكاة'),
          ],
        ),
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => TabBarView(
          controller: _tabs,
          children: [
            _prayerTab(state),
            _quranTab(state),
            _sadaqahTab(state),
            _fastingTab(state),
            _ZakatTab(state: state),
          ],
        ),
      ),
    );
  }

  Widget _prayerTab(AppState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const SizedBox(width: 86),
              for (final p in obligatoryPrayers)
                Expanded(
                  child: Text(prayerLabels[p]!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12)),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemBuilder: (context, i) {
              final d = _dayAt(i);
              final key = dayKey(d);
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _dayCell(d),
                    for (final p in obligatoryPrayers)
                      Expanded(child: _prayerCell(state, key, p)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _prayerCell(AppState state, String day, String prayer) {
    final status = state.prayers[day]?[prayer];
    return InkWell(
      onTap: () => _pickPrayerStatus(state, day, prayer),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          status?.icon ?? '·',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            color:
                status?.color ?? Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Future<void> _pickPrayerStatus(
      AppState state, String day, String prayer) async {
    final picked = await showModalBottomSheet<Object>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                  '${prayerLabels[prayer]} — ${weekdayNames[parseDayKey(day).weekday]} ${_dateLabel(parseDayKey(day))}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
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
    if (!mounted || picked == null) return; // سحب لتحت = إلغاء من غير تغيير
    await state.setPrayer(day, prayer, picked is PrayerStatus ? picked : null);
  }

  Widget _quranTab(AppState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: widget.openMushaf,
            icon: const Icon(Icons.menu_book),
            label: Text(state.lastStoppingAyah == null
                ? 'افتح المصحف وابدأ'
                : 'افتح المصحف من مكان ما وقفت (${ayahLabel(state.lastStoppingAyah!)})'),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemBuilder: (context, i) {
              final d = _dayAt(i);
              final key = dayKey(d);
              final ayahs = state.ayahsByDay[key] ?? 0;
              final stopping = state.stoppingByDay[key];
              return ListTile(
                leading: _dayCell(d),
                title: Text(
                    ayahs == 0 ? 'لسه ما قرأتش' : 'قرأت ${arNum(ayahs)} آية'),
                subtitle: stopping == null
                    ? null
                    : Text('وقفت عند ${ayahLabel(stopping)}'),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sadaqahTab(AppState state) {
    return ListView.builder(
      itemBuilder: (context, i) {
        final d = _dayAt(i);
        final key = dayKey(d);
        final types = state.sadaqah[key] ?? const <String>{};
        return ListTile(
          leading: _dayCell(d),
          title: Text(types.isEmpty
              ? 'علّم على صدقة النهاردة'
              : types.map(sadaqahLabel).join(' · ')),
          trailing: const Icon(Icons.add_circle_outline),
          onTap: () => _pickSadaqah(state, key, d),
        );
      },
    );
  }

  Future<void> _pickSadaqah(AppState state, String day, DateTime d) async {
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
                  Text('صدقات ${weekdayNames[d.weekday]} ${_dateLabel(d)}',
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

  Widget _fastingTab(AppState state) {
    return ListView.builder(
      itemBuilder: (context, i) {
        final d = _dayAt(i);
        final key = dayKey(d);
        final reason = state.fasting[key];
        return ListTile(
          leading: _dayCell(d),
          title: Text(reason == null ? 'ما صمتش' : 'صيام ${reason.label}'),
          trailing: const Icon(Icons.nightlight_round_outlined),
          onTap: () => _pickFasting(state, key, d),
        );
      },
    );
  }

  Future<void> _pickFasting(AppState state, String day, DateTime d) async {
    final picked = await showModalBottomSheet<Object>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('صيام ${weekdayNames[d.weekday]} ${_dateLabel(d)}',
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
    if (!mounted || picked == null) return;
    await state.setFasting(day, picked is FastingReason ? picked : null);
  }
}

/// حاسبة الزكاة + الحول + سجل الإخراج. الأرقام على الجهاز بس.
class _ZakatTab extends StatefulWidget {
  const _ZakatTab({required this.state});
  final AppState state;

  @override
  State<_ZakatTab> createState() => _ZakatTabState();
}

class _ZakatTabState extends State<_ZakatTab> {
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
              : '${_gregLabel(parseDayKey(hawl))} — ${gregorianToHijri(parseDayKey(hawl))}'),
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
              subtitle: Text(_gregLabel(parseDayKey(p['day'] as String))),
            ),
        ],
      ],
    );
  }

  String _gregLabel(DateTime d) =>
      '${arNum(d.day)} ${gregorianMonthNames[d.month - 1]} ${arNum(d.year)}';
}
