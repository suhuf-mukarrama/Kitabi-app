import 'package:flutter/material.dart';

import '../data/prayer_rulings.dart';

/// أحكام الصلاة: دروس قصيرة مبسطة تعليمية بأدلة مختصرة،
/// والمختلف فيه منبّه عليه من غير تعصب لمذهب.
class PrayerRulingsScreen extends StatelessWidget {
  const PrayerRulingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('أحكام الصلاة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'دروس قصيرة مبسطة تتعلم بيها صلاتك خطوة خطوة، '
              'والمختلف فيه بين المذاهب منبّه عليه. '
              'دي بداية للتعلم، وسؤال أهل العلم يفضل هو الأصل في النوازل.',
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
            ),
          ),
          for (final lesson in prayerLessons)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => _LessonScreen(lesson: lesson)),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(_lessonIcon(lesson.id),
                            size: 26, color: scheme.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(lesson.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 18)),
                            const SizedBox(height: 2),
                            Text(lesson.summary,
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right,
                          size: 26, color: scheme.primary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

IconData _lessonIcon(String id) => switch (id) {
      'conditions' => Icons.checklist_outlined,
      'wudu' => Icons.water_drop_outlined,
      'wudu_nullifiers' => Icons.do_not_disturb_outlined,
      'pillars' => Icons.account_balance_outlined,
      'times' => Icons.schedule_outlined,
      'congregation' => Icons.groups_outlined,
      'rows' => Icons.view_column_outlined,
      'latecomer' => Icons.directions_run_outlined,
      'sahw' => Icons.replay_outlined,
      'jumuah' => Icons.mosque_outlined,
      'janaza' => Icons.volunteer_activism_outlined,
      'eid' => Icons.celebration_outlined,
      'istisqa_kusuf' => Icons.cloud_outlined,
      'travel' => Icons.luggage_outlined,
      'sick' => Icons.healing_outlined,
      'sunnah_prayers' => Icons.nightlight_round_outlined,
      _ => Icons.menu_book_outlined,
    };

class _LessonScreen extends StatelessWidget {
  const _LessonScreen({required this.lesson});
  final PrayerLesson lesson;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Text(lesson.summary,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 16)),
          const SizedBox(height: 16),
          for (final point in lesson.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: scheme.tertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(point,
                        style: const TextStyle(fontSize: 17, height: 1.7)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          _sectionTitle(context, 'الدليل'),
          for (final e in lesson.evidence)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child:
                    Text(e, style: const TextStyle(fontSize: 16, height: 1.7)),
              ),
            ),
          if (lesson.note != null) ...[
            const SizedBox(height: 8),
            _sectionTitle(context, 'تنبيه وخلاف مشهور'),
            Text(lesson.note!,
                style: TextStyle(
                    fontSize: 16, height: 1.7, color: scheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Theme.of(context).colorScheme.primary)),
      );
}
