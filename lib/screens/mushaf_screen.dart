import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../data/app_state.dart';
import '../data/sample_quran.dart';

/// المصحف: نص حقيقي مش صور، خط بيكبر بزرار في الصفحة نفسها والصفحة
/// تطول وتتمرر، وشرح اختياري بمفتاح (مقفول افتراضيًا)، وزر «وقفت هنا».
///
/// النسخة دي فيها عينة صغيرة موثقة (الفاتحة وأول البقرة) لحد استيراد
/// نص Tanzil والتفسير الميسر بعد التحقق من الترخيص.
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key, required this.state});
  final AppState state;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  SampleAyah? _selected;

  double get _fontSize =>
      double.tryParse(widget.state.setting('mushaf_font_size') ?? '') ?? 24;
  bool get _sharhOn => widget.state.boolSetting('sharh_enabled');

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصحف'),
        actions: [
          IconButton(
            tooltip: 'تصغير الخط',
            icon:
                const Text('أ-', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => state.setSetting(
                'mushaf_font_size', (_fontSize - 2).clamp(16, 44).toString()),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Text('أ+',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            onPressed: () => state.setSetting(
                'mushaf_font_size', (_fontSize + 2).clamp(16, 44).toString()),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final todayAyahs = state.ayahsByDay[dayKey(DateTime.now())] ?? 0;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Text('الشرح (التفسير الميسر)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Switch(
                      value: _sharhOn,
                      onChanged: (v) =>
                          state.setSetting('sharh_enabled', v ? '1' : '0'),
                    ),
                  ],
                ),
              ),
              if (state.lastStoppingAyah != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                        'آخر وقوف: ${ayahLabel(state.lastStoppingAyah!)} · آيات النهاردة: ${arNum(todayAyahs)}'),
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final surah in [1, 2]) ...[
                      _surahHeader(surah),
                      const SizedBox(height: 12),
                      _basmala(surah),
                      const SizedBox(height: 8),
                      _surahText(surah),
                      const SizedBox(height: 24),
                    ],
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'دي عينة صغيرة للتجربة (الفاتحة وأول البقرة). '
                          'المصحف الكامل والشرح الرسمي يدخلوا بعد التحقق '
                          'من مصدر النص وترخيصه.',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_selected != null && _sharhOn)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Text(
                    'شرح ${ayahLabel(_selected!.globalNumber)}: ${_selected!.sampleSharh}',
                    style: const TextStyle(fontSize: 16, height: 1.8),
                  ),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _selected == null ? null : _stopHere,
                    icon: const Icon(Icons.bookmark),
                    label: Text(_selected == null
                        ? 'دوس على الآية اللي وقفت عندها'
                        : 'وقفت هنا (${ayahLabel(_selected!.globalNumber)})'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// شريط عنوان السورة: إطار أنيق بخلفية ورقية وحدود ذهبية هادية.
  Widget _surahHeader(int surah) {
    final first = sampleAyahs.firstWhere((a) => a.surah == surah);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('﴿ سورة ${first.surahName} ﴾',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              )),
          Text('الجزء ${arNum(first.juz)} · صفحة ${arNum(first.page)}',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
        ],
      ),
    );
  }

  /// البسملة مميزة: سطر لوحده في المنتصف، أكبر وأثقل من نص الآيات
  /// وبلون ذهبي هادئ مع زخرفة. في الفاتحة هي الآية الأولى نفسها
  /// (قابلة للدوس والوقوف عندها)، وفي غيرها تظهر قبل السورة من
  /// غير رقم، زي المصحف المطبوع (ما عدا التوبة عند اكتمال النص).
  Widget _basmala(int surah) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: _fontSize * 1.25,
      fontWeight: FontWeight.bold,
      height: 1.9,
      color: scheme.tertiary,
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
    );
    const basmalaText = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
    if (surah == 1) {
      final a = sampleAyahs.firstWhere((x) => x.globalNumber == 1);
      return Center(
        child: GestureDetector(
          onTap: () => setState(() => _selected = a),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: _selected?.globalNumber == a.globalNumber
                ? BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: Text('﴿ $basmalaText ﴾',
                textAlign: TextAlign.center, style: style),
          ),
        ),
      );
    }
    return Center(
      child: Text('﴿ $basmalaText ﴾',
          textAlign: TextAlign.center, style: style),
    );
  }

  Widget _surahText(int surah) {
    // الفاتحة: البسملة اتعرضت لوحدها فوق كآية أولى، فالنص يبدأ من ٢.
    final ayahs = sampleAyahs
        .where((a) => a.surah == surah && a.globalNumber != 1)
        .toList();
    return RichText(
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
          fontSize: _fontSize,
          height: 2.1,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        children: [
          for (final a in ayahs)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: () => setState(() => _selected = a),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: _selected?.globalNumber == a.globalNumber
                      ? BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        )
                      : null,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${a.text} '),
                      TextSpan(
                        text: '﴿${arNum(a.numberInSurah)}﴾ ',
                        style: TextStyle(
                          fontSize: _fontSize * 0.82,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.tertiary,
                        ),
                      ),
                    ]),
                    style: TextStyle(
                      fontSize: _fontSize,
                      height: 2.1,
                      fontFamilyFallback: const [
                        'Noto Naskh Arabic',
                        'serif'
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _stopHere() async {
    final state = widget.state;
    final end = _selected!.globalNumber;
    final last = state.lastStoppingAyah;
    // بداية الجلسة: بعد آخر وقوف لو مكمل لقدام، وإلا الآية نفسها (إعادة).
    final start = (last != null && end > last) ? last + 1 : end;
    final count = await state.recordStopping(startAyah: start, endAyah: end);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'اتسجل وقوفك عند ${ayahLabel(end)}، وقرأت ${arNum(count)} آية في الجلسة دي.')),
    );
  }
}
