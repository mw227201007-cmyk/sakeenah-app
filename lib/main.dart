import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/repository.dart';
import 'screens/adhkar_screen.dart';
import 'screens/duas_screen.dart';
import 'screens/fiqh_screen.dart';
import 'screens/global_search_sheet.dart';
import 'screens/hadith_screen.dart';
import 'screens/prophets_screen.dart';
import 'screens/settings_favorites_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();
  await SakeenahRepository.instance.ensureCoreLoaded();
  runApp(SakeenahApp(appState: appState));
}

class SakeenahApp extends StatelessWidget {
  final AppState appState;
  const SakeenahApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (_, __) {
        return MaterialApp(
          title: 'سكينة',
          debugShowCheckedModeBanner: false,
          theme: SakeenahTheme.light(),
          darkTheme: SakeenahTheme.dark(),
          themeMode: appState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeShell(appState: appState),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState appState;
  const HomeShell({super.key, required this.appState});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = [
    'الأحاديث الصحيحة',
    'الأدعية المأثورة',
    'الأذكار والسبحة',
    'الفقه الميسّر',
    'قصص الأنبياء',
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final screens = [
      HadithScreen(appState: widget.appState),
      DuasScreen(appState: widget.appState),
      AdhkarScreen(appState: widget.appState),
      FiqhScreen(appState: widget.appState),
      ProphetsScreen(appState: widget.appState),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.nights_stay_rounded, color: SakeenahTheme.goldLight, size: 19),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_titles[_index], style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700)),
                Text(
                  'من أقوال الرسول • بدون إنترنت',
                  style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6), fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'بحث شامل في كل الأقسام',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => showGlobalSearchSheet(context, widget.appState),
          ),
          IconButton(
            tooltip: 'المفضلة',
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => showFavoritesSheet(context, widget.appState),
          ),
          IconButton(
            tooltip: 'الإعدادات والمصادر',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showSettingsSheet(context, widget.appState),
          ),
        ],
      ),
      body: screens[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'الأحاديث',
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism_rounded),
            label: 'الأدعية',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'الأذكار',
          ),
          NavigationDestination(
            icon: Icon(Icons.mosque_outlined),
            selectedIcon: Icon(Icons.mosque_rounded),
            label: 'الفقه',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_edu_outlined),
            selectedIcon: Icon(Icons.history_edu_rounded),
            label: 'الأنبياء',
          ),
        ],
      ),
    );
  }
}
