import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/app_state.dart';
import 'data/database.dart';
import 'screens/mushaf_screen.dart';
import 'screens/result_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final state = AppState(db);
  await state.load();
  runApp(KitabiApp(state: state));
}

class KitabiApp extends StatelessWidget {
  const KitabiApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'كتابي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // ثيم ورقي هادئ: خلفية فاتحة دافئة ولمسات بني/ذهبي محدودة،
      // بدل الأخضر الصارخ اللي محمد لاحظه في النسخة الأولى.
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFBF6EC),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF6B5433),
          onPrimary: Color(0xFFFFFFFF),
          primaryContainer: Color(0xFFF1E8D8),
          onPrimaryContainer: Color(0xFF4A3A22),
          secondary: Color(0xFF8A7A5C),
          onSecondary: Color(0xFFFFFFFF),
          secondaryContainer: Color(0xFFEDE6D6),
          onSecondaryContainer: Color(0xFF4A3F2C),
          tertiary: Color(0xFF9A7B2D),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF2B2620),
          onSurfaceVariant: Color(0xFF6E6558),
          surfaceContainerHighest: Color(0xFFF3EDE0),
          outline: Color(0xFFD8CDB8),
          outlineVariant: Color(0xFFE7DFCE),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFAF7F0),
          foregroundColor: Color(0xFF2B2620),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFFFFDF8),
          indicatorColor: const Color(0xFFF1E8D8),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.bold
                  : FontWeight.normal,
              color: const Color(0xFF2B2620),
            ),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE7DFCE)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF3EDE0),
          side: const BorderSide(color: Color(0xFFE7DFCE)),
          labelStyle: const TextStyle(color: Color(0xFF2B2620)),
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFFE7DFCE)),
      ),
      home: HomeShell(state: state),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pages = [
      ResultScreen(state: state, openMushaf: () => setState(() => _index = 1)),
      MushafScreen(state: state),
      StatsScreen(state: state),
      SettingsScreen(state: state),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFFDF8),
          border: Border(top: BorderSide(color: Color(0xFFEDE2CE))),
          boxShadow: [
            BoxShadow(
                color: Color(0x14000000),
                blurRadius: 14,
                offset: Offset(0, -4)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            child: Row(
              children: [
                for (final (i, icon, label) in [
                  (0, Icons.bar_chart, 'النتيجة'),
                  (1, Icons.menu_book_outlined, 'المصحف'),
                  (2, Icons.calculate_outlined, 'حاسب نفسك'),
                  (3, Icons.settings_outlined, 'الإعدادات'),
                ])
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _index = i),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 38,
                            decoration: BoxDecoration(
                              color: _index == i
                                  ? const Color(0xFF9A6228)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(icon,
                                size: 25,
                                color: _index == i
                                    ? Colors.white
                                    : const Color(0xFF7A6A52)),
                          ),
                          const SizedBox(height: 3),
                          Text(label,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: _index == i
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: const Color(0xFF4A3A22))),
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: _index == i
                                  ? const Color(0xFFC08A3E)
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
