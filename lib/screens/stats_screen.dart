import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../core/reading_math.dart';
import '../data/adhkar.dart';
import '../data/app_state.dart';
import '../data/surah_readings.dart';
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
          var duhaDays = 0, qiyamDays = 0;
          var morningDays = 0, eveningDays = 0, sleepDays = 0, tasbih30 = 0;
          var surahs30 = 0, mulkNights30 = 0;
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
            if (dayPrayers['duha'] != null &&
                dayPrayers['duha'] != PrayerStatus.excused) {
              duhaDays++;
            }
            if (dayPrayers['qiyam'] != null &&
                dayPrayers['qiyam'] != PrayerStatus.excused) {
              qiyamDays++;
            }
            if (morningAdhkar.every(
                (d) => state.adhkarCount(key, 'morning', d.id) >= d.repeat)) {
              morningDays++;
            }
            if (eveningAdhkar.every(
                (d) => state.adhkarCount(key, 'evening', d.id) >= d.repeat)) {
              eveningDays++;
            }
            if (sleepAdhkar.every(
                (d) => state.adhkarCount(key, 'sleep', d.id) >= d.repeat)) {
              sleepDays++;
            }
            tasbih30 += state.tasbihTotal(key);
            surahs30 += state.surahReadings[key]?.length ?? 0;
            if (state.isSurahRead(key, 67)) mulkNights30++;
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
              // الضحى والقيام يظهروا لو مفعلين، أو لو فيه تسجيل قديم
              // حتى لو اتقفلوا بعدين عشان مجهود المستخدم ما يختفيش.
              if (state.showDuha || duhaDays > 0)
                _card(context, '☀️', 'أيام صلاة الضحى (آخر ٣٠)',
                    '${arNum(duhaDays)} يوم'),
              if (state.showQiyam || qiyamDays > 0)
                _card(context, '🌌', 'أيام صلاة القيام (آخر ٣٠)',
                    '${arNum(qiyamDays)} يوم'),
              _card(context, '🌅', 'أيام أذكار الصباح كاملة (آخر ٣٠)',
                  '${arNum(morningDays)} يوم'),
              _card(context, '🌇', 'أيام أذكار المساء كاملة (آخر ٣٠)',
                  '${arNum(eveningDays)} يوم'),
              _card(context, '🌌', 'أيام أذكار النوم كاملة (آخر ٣٠)',
                  '${arNum(sleepDays)} يوم'),
              _card(context, '📿', 'تسبيح آخر ٣٠ يوم', arNum(tasbih30)),
              _card(context, '🕋', 'أسابيع الكهف المتتالية',
                  '${arNum(kahfFridayStreak(state.surahReadingDays(18), now))} أسبوع'),
              _card(context, '📖', 'سور مسجلة قراءتها (آخر ٣٠)',
                  '${arNum(surahs30)} سورة'),
              _card(context, '🌙', 'ليالي سورة الملك (آخر ٣٠)',
                  '${arNum(mulkNights30)} ليلة'),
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
