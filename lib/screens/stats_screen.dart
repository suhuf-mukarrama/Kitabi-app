import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../core/reading_math.dart';
import '../data/app_state.dart';
import '../models.dart';

/// حاسب نفسك: صورة هادية لتقدمك، تشجعك تزود من غير جلد.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حاسب نفسك')),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final now = DateTime.now();
          var ayahs7 = 0, ayahs30 = 0;
          var fullPrayerDays = 0, sadaqahDays = 0, fastingDays = 0;
          for (var i = 0; i < 30; i++) {
            final key = dayKey(DateTime(now.year, now.month, now.day - i));
            final a = state.ayahsByDay[key] ?? 0;
            ayahs30 += a;
            if (i < 7) ayahs7 += a;
            final dayPrayers = state.prayers[key] ?? const {};
            if (obligatoryPrayers.every((p) =>
                dayPrayers[p] != null && dayPrayers[p] != PrayerStatus.late)) {
              fullPrayerDays++;
            }
            if ((state.sadaqah[key] ?? const {}).isNotEmpty) sadaqahDays++;
            if (state.fasting.containsKey(key)) fastingDays++;
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('اللهم اجعل كتابي في يميني',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 4),
              const Text('دي صورتك آخر ٣٠ يوم، عشان تشوف تزود في إيه.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              _card(context, '📖', 'آيات آخر ٧ أيام', arNum(ayahs7)),
              _card(context, '📚', 'آيات آخر ٣٠ يوم', arNum(ayahs30)),
              _card(context, '🕌', 'أيام صلواتها كاملة (آخر ٣٠)',
                  '${arNum(fullPrayerDays)} يوم'),
              _card(context, '🤲', 'أيام فيها صدقة (آخر ٣٠)',
                  '${arNum(sadaqahDays)} يوم'),
              _card(context, '🌙', 'أيام صيام (آخر ٣٠)',
                  '${arNum(fastingDays)} يوم'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'تقدم الختمة: ${arNum(state.khatmaProgress)} من ${arNum(6236)} آية',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                          value:
                              ReadingMath.khatmaFraction(state.khatmaProgress)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'يوم فات مش نهاية، باب الرجوع مفتوح دايمًا.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'قال رسول الله ﷺ: «أيُّ العملِ أحبُّ إلى اللهِ؟ '
                'قال: أدومُه وإن قَلَّ»',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'رواه البخاري ومسلم',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context, String icon, String title, String value) {
    return Card(
      child: ListTile(
        leading: Text(icon, style: const TextStyle(fontSize: 24)),
        title: Text(title),
        trailing: Text(value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
    );
  }
}
