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
                      Center(
                        child: Chip(
                            label: Text(
                                'سورة ${sampleAyahs.firstWhere((a) => a.surah == surah).surahName}')),
                      ),
                      const SizedBox(height: 8),
                      _surahText(surah),
                      const SizedBox(height: 20),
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

  Widget _surahText(int surah) {
    final ayahs = sampleAyahs.where((a) => a.surah == surah).toList();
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
                  child: Text(
                    '${a.text} ﴿${arNum(a.numberInSurah)}﴾ ',
                    style: TextStyle(fontSize: _fontSize, height: 2.1),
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
