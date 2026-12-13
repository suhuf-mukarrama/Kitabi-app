import 'package:flutter/material.dart';

import '../core/arabic.dart';
import '../data/app_state.dart';
import '../data/quran_data.dart';

/// المصحف الكامل: نص عثماني حقيقي (Tanzil) مش صور، خط بيكبر بزرار
/// في الصفحة نفسها والصفحة تطول وتتمرر، تنقل بالسورة والصفحة
/// والجزء وفهرس وبحث، شرح اختياري بمفتاح (مقفول افتراضيًا) هو
/// التفسير الميسر، وزر «وقفت هنا» بيحسب آيات اليوم والختمة.
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key, required this.state});
  final AppState state;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  QuranRepository? _repo;
  String? _loadError;
  int _page = 1;
  Ayah? _selected;
  final _scroll = ScrollController();

  double get _fontSize =>
      double.tryParse(widget.state.setting('mushaf_font_size') ?? '') ?? 24;
  bool get _sharhOn => widget.state.boolSetting('sharh_enabled');

  @override
  void initState() {
    super.initState();
    QuranRepository.load().then((repo) {
      if (!mounted) return;
      setState(() {
        _repo = repo;
        final stop = widget.state.lastStoppingAyah;
        _page = stop == null ? 1 : repo.pageOfAyah(stop);
      });
    }).catchError((Object e) {
      if (mounted) {
        setState(() => _loadError = 'حصلت مشكلة في تحميل المصحف: $e');
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goToPage(int page, {Ayah? select}) {
    setState(() {
      _page = page.clamp(1, 604);
      _selected = select;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _goToAyah(int global) {
    final repo = _repo!;
    _goToPage(repo.pageOfAyah(global), select: repo.ayah(global));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final repo = _repo;
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصحف'),
        actions: [
          IconButton(
            tooltip: 'بحث في الآيات',
            icon: const Icon(Icons.search),
            onPressed: repo == null ? null : _openSearch,
          ),
          IconButton(
            tooltip: 'فهرس السور',
            icon: const Icon(Icons.list_alt),
            onPressed: repo == null ? null : _openIndex,
          ),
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
          if (_loadError != null) {
            return Center(child: Text(_loadError!));
          }
          if (repo == null) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('بنجهز المصحف الكامل...'),
                ],
              ),
            );
          }
          final todayAyahs = state.ayahsByDay[dayKey(DateTime.now())] ?? 0;
          final pageAyahs = repo.pageAyahs(_page);
          final first = pageAyahs.first;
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'سورة ${repo.surah(first.surah).name} · '
                        'الجزء ${arNum(first.juz)} · صفحة ${arNum(_page)} من ٦٠٤',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (state.lastStoppingAyah != null)
                      TextButton.icon(
                        onPressed: () => _goToAyah(state.lastStoppingAyah!),
                        icon: const Icon(Icons.bookmark, size: 18),
                        label: Text(
                            'مكان وقوفي: ${ayahLabel(state.lastStoppingAyah!)}'),
                      ),
                  ],
                ),
              ),
              if (state.lastStoppingAyah != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('آيات النهاردة: ${arNum(todayAyahs)}'),
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  children: _pageWidgets(repo, pageAyahs),
                ),
              ),
              if (_selected != null && _sharhOn)
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 180),
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: SingleChildScrollView(
                    child: Text(
                      'تفسير ${_selected!.label}: ${_selected!.tafsir}'
                      '${_selected!.tafsirFootnotes.isEmpty ? '' : '\n${_selected!.tafsirFootnotes}'}',
                      style: const TextStyle(fontSize: 16, height: 1.8),
                    ),
                  ),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'الصفحة اللي قبلها',
                        icon: const Icon(Icons.chevron_right),
                        onPressed:
                            _page > 1 ? () => _goToPage(_page - 1) : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _selected == null ? null : _stopHere,
                          icon: const Icon(Icons.bookmark),
                          label: Text(_selected == null
                              ? 'دوس على الآية اللي وقفت عندها'
                              : 'وقفت هنا (${_selected!.label})'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'الصفحة اللي بعدها',
                        icon: const Icon(Icons.chevron_left),
                        onPressed:
                            _page < 604 ? () => _goToPage(_page + 1) : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// محتوى الصفحة: عناوين سور وبسملة لما سورة تبدأ، ونص الآيات
  /// متصل وكل آية قابلة للدوس.
  List<Widget> _pageWidgets(QuranRepository repo, List<Ayah> pageAyahs) {
    final widgets = <Widget>[];
    var i = 0;
    while (i < pageAyahs.length) {
      final surah = pageAyahs[i].surah;
      final group = <Ayah>[];
      while (i < pageAyahs.length && pageAyahs[i].surah == surah) {
        group.add(pageAyahs[i]);
        i++;
      }
      if (group.first.numberInSurah == 1) {
        widgets.add(_surahHeader(repo, surah));
        widgets.add(const SizedBox(height: 12));
        if (surah != 9) {
          widgets.add(_basmala(repo, surah));
          widgets.add(const SizedBox(height: 8));
        }
      }
      // الفاتحة: البسملة هي الآية الأولى واتعرضت لوحدها فوق.
      final textAyahs =
          surah == 1 ? group.where((a) => a.numberInSurah != 1) : group;
      if (textAyahs.isNotEmpty) widgets.add(_ayahsText(textAyahs.toList()));
      widgets.add(const SizedBox(height: 24));
    }
    return widgets;
  }

  Widget _surahHeader(QuranRepository repo, int surah) {
    final info = repo.surah(surah);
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
          Text('﴿ سورة ${info.name} ﴾',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: scheme.onPrimaryContainer,
              )),
          Text(
              '${info.isMeccan ? 'مكية' : 'مدنية'} · ${arNum(info.ayahCount)} آية',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
        ],
      ),
    );
  }

  /// البسملة مميزة: سطر لوحده في المنتصف، أكبر وأثقل من نص الآيات
  /// وبلون ذهبي هادئ. في الفاتحة هي الآية الأولى نفسها وقابلة
  /// للدوس والوقوف عندها، وفي غيرها تظهر قبل السورة من غير رقم
  /// زي المصحف المطبوع (ما عدا التوبة).
  Widget _basmala(QuranRepository repo, int surah) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: _fontSize * 1.25,
      fontWeight: FontWeight.bold,
      height: 1.9,
      color: scheme.tertiary,
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
    );
    const basmalaText = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
    if (surah == 1) {
      final a = repo.ayah(1);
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

  Widget _ayahsText(List<Ayah> ayahs) {
    final scheme = Theme.of(context).colorScheme;
    return RichText(
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
          fontSize: _fontSize,
          height: 2.1,
          color: scheme.onSurface,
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
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        )
                      : null,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${a.displayText} '),
                      TextSpan(
                        text: '﴿${arNum(a.numberInSurah)}﴾ ',
                        style: TextStyle(
                          fontSize: _fontSize * 0.82,
                          fontWeight: FontWeight.bold,
                          color: scheme.tertiary,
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

  Future<void> _openIndex() async {
    final repo = _repo!;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var filter = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final surahs = repo.surahs
                .where((s) =>
                    filter.isEmpty ||
                    normalizeArabic(s.name)
                        .contains(normalizeArabic(filter)) ||
                    s.index.toString() == filter)
                .toList();
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.8,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                labelText: 'دور على سورة بالاسم أو الرقم',
                                prefixIcon: Icon(Icons.search),
                              ),
                              onChanged: (v) =>
                                  setSheetState(() => filter = v.trim()),
                            ),
                          ),
                          IconButton(
                            tooltip: 'روح لجزء',
                            icon: const Icon(Icons.menu_book_outlined),
                            onPressed: () async {
                              final juz = await _askNumber(
                                  'روح لجزء', 'رقم الجزء من ١ لـ ٣٠', 1, 30);
                              if (juz != null && context.mounted) {
                                Navigator.pop(
                                    context, repo.juzStartGlobal(juz));
                              }
                            },
                          ),
                          IconButton(
                            tooltip: 'روح لصفحة',
                            icon: const Icon(Icons.description_outlined),
                            onPressed: () async {
                              final page = await _askNumber(
                                  'روح لصفحة', 'رقم الصفحة من ١ لـ ٦٠٤', 1, 604);
                              if (page != null && context.mounted) {
                                Navigator.pop(
                                    context, repo.pageStartGlobal(page));
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: surahs.length,
                        itemBuilder: (context, i) {
                          final s = surahs[i];
                          return ListTile(
                            leading: CircleAvatar(
                                child: Text(arNum(s.index),
                                    style: const TextStyle(fontSize: 13))),
                            title: Text('سورة ${s.name}'),
                            subtitle: Text(
                                '${s.isMeccan ? 'مكية' : 'مدنية'} · ${arNum(s.ayahCount)} آية · صفحة ${arNum(repo.pageOfAyah(s.startGlobal))}'),
                            onTap: () =>
                                Navigator.pop(context, s.startGlobal),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (chosen != null) _goToAyah(chosen);
  }

  Future<int?> _askNumber(String title, String label, int min, int max) {
    final controller = TextEditingController();
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(controller.text.trim());
              Navigator.pop(
                  context, (v != null && v >= min && v <= max) ? v : null);
            },
            child: const Text('روح'),
          ),
        ],
      ),
    );
  }

  Future<void> _openSearch() async {
    final repo = _repo!;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var results = <Ayah>[];
        return StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.8,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'دور في آيات القرآن (من غير تشكيل)',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) =>
                          setSheetState(() => results = repo.search(v)),
                    ),
                  ),
                  Expanded(
                    child: results.isEmpty
                        ? const Center(
                            child: Text('اكتب كلمة من الآية وهتظهر النتائج'))
                        : ListView.builder(
                            itemCount: results.length,
                            itemBuilder: (context, i) {
                              final a = results[i];
                              return ListTile(
                                title: Text(a.label,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                subtitle: Text(a.displayText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                                onTap: () =>
                                    Navigator.pop(context, a.globalNumber),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (chosen != null) _goToAyah(chosen);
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
