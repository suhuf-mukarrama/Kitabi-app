import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => ListView(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('كتابي',
                      style:
                          TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('اللهم اجعل كتابي في يميني',
                      style: TextStyle(fontSize: 16)),
                  SizedBox(height: 8),
                  Text(
                    'صحيفتك بينك وبين ربنا: صلاة وقرآن وصدقة وصيام وزكاة، '
                    'ترجع لها وتشوف مقصر في إيه وتزود. '
                    'بياناتك على جهازك بس، من غير حسابات ولا تتبع ولا إعلانات.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            SwitchListTile(
              title: const Text('الشرح في المصحف (التفسير الميسر)'),
              subtitle: const Text('مقفول افتراضيًا، شغله لو عايز الشرح يظهر.'),
              value: state.boolSetting('sharh_enabled'),
              onChanged: (v) =>
                  state.setSetting('sharh_enabled', v ? '1' : '0'),
            ),
            SwitchListTile(
              title: const Text('إظهار صلاة الضحى'),
              subtitle: const Text(
                  'اختيارية، مقفولة افتراضيًا. مفتاحها موجود كمان في شاشة «الصلاة» نفسها.'),
              value: state.showDuha,
              onChanged: (v) => state.setSetting('show_duha', v ? '1' : '0'),
            ),
            SwitchListTile(
              title: const Text('إظهار صلاة القيام'),
              subtitle: const Text(
                  'اختيارية، مقفولة افتراضيًا. مفتاحها موجود كمان في شاشة «الصلاة» نفسها.'),
              value: state.showQiyam,
              onChanged: (v) => state.setSetting('show_qiyam', v ? '1' : '0'),
            ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: const Text('نسخة احتياطية من سجلك'),
              subtitle: const Text('انسخ بياناتك واحفظها في مكان أمين.'),
              onTap: () => _export(context),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('عن النسخة دي'),
              subtitle: Text(
                'المصحف كامل: ١١٤ سورة و٦٢٣٦ آية و٦٠٤ صفحات، '
                'والتفسير الميسر لكل آية. التاريخ الهجري بتقويم '
                'أم القرى الرسمي.',
              ),
            ),
            const ListTile(
              leading: Icon(Icons.menu_book_outlined),
              title: Text('مصادر النص والتفسير'),
              subtitle: SelectableText(
                'نص القرآن العثماني (إصدار 1.1) من مشروع Tanzil، '
                'منقول حرفيًا دون تغيير برخصة CC BY 3.0: '
                'https://tanzil.net\n'
                'بيانات السور والأجزاء والصفحات من Tanzil برضه.\n'
                'التفسير الميسر من مجمع الملك فهد لطباعة المصحف '
                'الشريف، عبر موسوعة القرآن الكريم QuranEnc.com '
                '(arabic_moyassar، إصدار 1.0.0)، ويعاد نشره دون '
                'تعديل حسب شروط QuranEnc.com.\n'
                'خط المصحف: Amiri Quran إصدار 1.003 من مشروع '
                'Amiri (Alif Type)، برخصة SIL Open Font License '
                '1.1: https://github.com/aliftype/amiri',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final data = {
      'exported_at': DateTime.now().toIso8601String(),
      'prayers': state.prayers
          .map((day, m) => MapEntry(day, m.map((p, s) => MapEntry(p, s.name)))),
      'fasting': state.fasting.map((d, r) => MapEntry(d, r.name)),
      'sadaqah': state.sadaqah.map((d, s) => MapEntry(d, s.toList())),
      'ayahs_by_day': state.ayahsByDay,
      'khatma_progress': state.khatmaProgress,
      'settings': state.settings,
    };
    final text = const JsonEncoder.withIndent('  ').convert(data);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('اتنسخت النسخة الاحتياطية، الصقها في مكان أمين.')),
    );
  }
}
