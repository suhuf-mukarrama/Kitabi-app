import 'dart:async';

import 'package:flutter/gestures.dart';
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
  PageController? _pageController;
  Ayah? _pendingSelect;
  bool _controlsVisible = true;
  Offset? _tapDownPos;
  DateTime? _tapDownAt;
  DateTime? _lastAyahGestureAt;

  double get _fontSize =>
      double.tryParse(widget.state.setting('mushaf_font_size') ?? '') ?? 27;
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
        _pageController = PageController(initialPage: _page - 1);
      });
    }).catchError((Object e) {
      if (mounted) {
        setState(() => _loadError = 'حصلت مشكلة في تحميل المصحف: $e');
      }
    });
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _goToPage(int page, {Ayah? select}) {
    final target = page.clamp(1, 604);
    _pendingSelect = select;
    setState(() {
      _page = target;
      _selected = select;
    });
    final controller = _pageController;
    if (controller != null && controller.hasClients) {
      final current = controller.page?.round() ?? target - 1;
      if ((target - 1 - current).abs() == 1) {
        controller.animateToPage(target - 1,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut);
      } else if (current != target - 1) {
        controller.jumpToPage(target - 1);
      }
    }
  }

  /// السحب شمال ويمين بين الصفحات: في اتجاه RTL العربي الصفحة
  /// اللي بعدها على الشمال زي الكتاب العربي، فالسحب لليمين يجيب
  /// الصفحة اللي بعدها والسحب لليسار يرجع للي قبلها.
  void _onPageChanged(int index) {
    setState(() {
      _page = index + 1;
      if (_pendingSelect == null ||
          _repo!.pageOfAyah(_pendingSelect!.globalNumber) != _page) {
        _selected = null;
      } else {
        _selected = _pendingSelect;
      }
    });
    _pendingSelect = null;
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
      backgroundColor: const Color(0xFFF6E8D2),
      appBar: _controlsVisible
          ? AppBar(
              backgroundColor: const Color(0xFFF1DFC2),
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
                  icon: const Text('أ-',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () => state.setSetting('mushaf_font_size',
                      (_fontSize - 2).clamp(18, 48).toString()),
                ),
                IconButton(
                  tooltip: 'تكبير الخط',
                  icon: const Text('أ+',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  onPressed: () => state.setSetting('mushaf_font_size',
                      (_fontSize + 2).clamp(18, 48).toString()),
                ),
              ],
            )
          : null,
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
          return Column(
            children: [
              if (_controlsVisible)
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
              if (_controlsVisible)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('آيات النهاردة: ${arNum(todayAyahs)}'),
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
              Expanded(
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (e) {
                    _tapDownPos = e.position;
                    _tapDownAt = DateTime.now();
                  },
                  onPointerUp: (e) {
                    final down = _tapDownPos;
                    final at = _tapDownAt;
                    _tapDownPos = null;
                    _tapDownAt = null;
                    if (down == null || at == null) return;
                    final moved = (e.position - down).distance;
                    final quick =
                        DateTime.now().difference(at).inMilliseconds < 300;
                    final ayahGesture = _lastAyahGestureAt != null &&
                        DateTime.now()
                                .difference(_lastAyahGestureAt!)
                                .inMilliseconds <
                            400;
                    if (moved < 12 && quick && !ayahGesture) {
                      setState(() => _controlsVisible = !_controlsVisible);
                    }
                  },
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: 604,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) => ListView(
                      key: PageStorageKey('mushaf-page-${index + 1}'),
                      padding: const EdgeInsets.all(16),
                      children: _pageWidgets(repo, repo.pageAyahs(index + 1)),
                    ),
                  ),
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
              if (_controlsVisible)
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
    final first = pageAyahs.first;
    final hizb = (first.hizbQuarter + 3) ~/ 4;
    final widgets = <Widget>[
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('سورة ${repo.surah(first.surah).name}',
              style: const TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: 19,
                  color: Color(0xFF6B5433))),
          Text('الجزء ${arNum(first.juz)} · الحزب ${arNum(hizb)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A7355))),
        ],
      ),
      const Divider(color: Color(0xFFD8C3A0), height: 18),
    ];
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
    widgets.add(Center(
      child: Text('— ${arNum(pageAyahs.first.page)} —',
          style: const TextStyle(fontSize: 13, color: Color(0xFF8A7355))),
    ));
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
                fontSize: 22,
                fontFamily: 'AmiriQuran',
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
    final style = TextStyle(
      fontSize: _fontSize * 1.25,
      fontWeight: FontWeight.bold,
      height: 1.9,
      color: const Color(0xFF7A5A1E),
      fontFamily: 'AmiriQuran',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
    );
    const basmalaText = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ';
    if (surah == 1) {
      final a = repo.ayah(1);
      return Center(
        child: GestureDetector(
          onTap: () {
            _lastAyahGestureAt = DateTime.now();
            setState(() => _selected = a);
          },
          onLongPress: () {
            _lastAyahGestureAt = DateTime.now();
            _openAyahCard(a);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: widget.state.lastStoppingAyah == a.globalNumber
                ? BoxDecoration(
                    // آية الوقوف: ذهبي غامق واضح أغمق بكتير من بيج
                    // الصفحة (0xFFF6E8D2) عشان تبان على طول،
                    // ويغلب تظليل الاختيار لو هي نفس الآية.
                    color: const Color(0xFFD9B36A),
                    borderRadius: BorderRadius.circular(8),
                  )
                : _selected?.globalNumber == a.globalNumber
                    ? BoxDecoration(
                        color: const Color(0xFFE8D2A8),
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
      child:
          Text('﴿ $basmalaText ﴾', textAlign: TextAlign.center, style: style),
    );
  }

  /// نص الآيات متصل ومتدفق في فقرة واحدة مضبوطة الطرفين زي
  /// المصحف المطبوع، وعلامة الآية بعد كل آية، والدوس والضغطة
  /// المطولة شغالين على كل آية من النص المتصل نفسه.
  Widget _ayahsText(List<Ayah> ayahs) {
    return _AyahsText(
      ayahs: ayahs,
      fontSize: _fontSize,
      selectedGlobal: _selected?.globalNumber,
      bookmarkGlobal: widget.state.lastStoppingAyah,
      onTap: (a) {
        _lastAyahGestureAt = DateTime.now();
        setState(() => _selected = a);
      },
      onLongPress: (a) {
        _lastAyahGestureAt = DateTime.now();
        _openAyahCard(a);
      },
    );
  }

  /// بطاقة الآية بالضغطة المطولة: نصها وتفسيرها الميسر وزر وقفت هنا.
  Future<void> _openAyahCard(Ayah a) async {
    setState(() => _selected = a);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF9F0DE),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(a.label,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 17)),
                const SizedBox(height: 12),
                Text('${a.displayText} ﴿${arNum(a.numberInSurah)}﴾',
                    style: TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: _fontSize,
                        height: 2.0,
                        color: const Color(0xFF241A10))),
                const Divider(height: 28),
                const Text('التفسير الميسر',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF7A5A1E))),
                const SizedBox(height: 8),
                Text(
                    '${a.tafsir}'
                    '${a.tafsirFootnotes.isEmpty ? '' : '\n${a.tafsirFootnotes}'}',
                    style: const TextStyle(fontSize: 16, height: 1.9)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _stopHere();
                  },
                  icon: const Icon(Icons.bookmark),
                  label: Text('وقفت هنا (${a.label})'),
                ),
              ],
            ),
          ),
        ),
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
                    normalizeArabic(s.name).contains(normalizeArabic(filter)) ||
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
                              final page = await _askNumber('روح لصفحة',
                                  'رقم الصفحة من ١ لـ ٦٠٤', 1, 604);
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
                            onTap: () => Navigator.pop(context, s.startGlobal),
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

/// فقرة آيات متصلة: كل آية TextSpan بـrecognizer خاص بيها،
/// الدوس يختارها والضغطة المطولة (٥٠٠ مللي ثانية) تفتح بطاقتها.
class _AyahsText extends StatefulWidget {
  const _AyahsText({
    required this.ayahs,
    required this.fontSize,
    required this.selectedGlobal,
    required this.bookmarkGlobal,
    required this.onTap,
    required this.onLongPress,
  });
  final List<Ayah> ayahs;
  final double fontSize;
  final int? selectedGlobal;

  /// آية الوقوف المحفوظة، تتعلم بلون أغمق قليلًا من الصفحة.
  final int? bookmarkGlobal;
  final void Function(Ayah) onTap;
  final void Function(Ayah) onLongPress;

  @override
  State<_AyahsText> createState() => _AyahsTextState();
}

class _AyahsTextState extends State<_AyahsText> {
  final List<TapGestureRecognizer> _recognizers = [];
  Timer? _longPressTimer;
  bool _longPressFired = false;

  TapGestureRecognizer _recognizerFor(Ayah a) {
    final r = TapGestureRecognizer()
      ..onTapDown = (_) {
        _longPressFired = false;
        _longPressTimer?.cancel();
        _longPressTimer = Timer(const Duration(milliseconds: 500), () {
          _longPressFired = true;
          widget.onLongPress(a);
        });
      }
      ..onTapUp = (_) {
        _longPressTimer?.cancel();
        if (!_longPressFired) widget.onTap(a);
      }
      ..onTapCancel = () => _longPressTimer?.cancel();
    _recognizers.add(r);
    return r;
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // الـrecognizers بتتخلص منها في dispose بس، عشان إعادة البناء
    // أثناء دوسة أو ضغطة مطولة ما تكسرش الإيماءة الجارية.
    // آية الوقوف: ذهبي غامق واضح أغمق بكتير من بيج الصفحة
    // (0xFFF6E8D2) عشان تبان، ويغلب تظليل الاختيار الأفتح
    // لو المختارة بالدوس هي نفس آية الوقوف (كان التظليل الفاتح
    // بيغطيها فما تبانش). التظليل بيغطي نص الآية وعلامتها.
    const bookmarkColor = Color(0xFFD9B36A);
    const highlight = Color(0xFFE8D2A8);
    Color? bgFor(Ayah a) => widget.bookmarkGlobal == a.globalNumber
        ? bookmarkColor
        : widget.selectedGlobal == a.globalNumber
            ? highlight
            : null;
    return RichText(
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: TextStyle(
          fontSize: widget.fontSize,
          height: 2.1,
          color: const Color(0xFF241A10),
          fontFamily: 'AmiriQuran',
          fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
        ),
        children: [
          for (final a in widget.ayahs) ...[
            TextSpan(
              text: '${a.displayText} ',
              recognizer: _recognizerFor(a),
              style: bgFor(a) == null
                  ? null
                  : TextStyle(backgroundColor: bgFor(a)),
            ),
            TextSpan(
              text: '﴿${arNum(a.numberInSurah)}﴾ ',
              recognizer: _recognizerFor(a),
              style: TextStyle(
                fontSize: widget.fontSize * 0.85,
                color: widget.bookmarkGlobal == a.globalNumber
                    ? const Color(0xFF5C4310)
                    : const Color(0xFF9A7B2D),
                fontFamily: 'AmiriQuran',
                backgroundColor: bgFor(a),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
