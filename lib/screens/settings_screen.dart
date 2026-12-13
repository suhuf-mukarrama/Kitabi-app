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
                'نسخة أولى للتجربة: المصحف فيها عينة صغيرة موثقة '
                '(الفاتحة وأول البقرة) لحد استيراد النص الكامل والشرح '
                'الرسمي بعد التحقق من الترخيص. التاريخ الهجري حسابي '
                'تقريبي للعرض.',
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
