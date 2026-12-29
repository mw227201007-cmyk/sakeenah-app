import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/repository.dart';
import 'screens/adhkar_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/duas_screen.dart';
import 'screens/fiqh_screen.dart';
import 'screens/global_search_sheet.dart';
import 'screens/hadith_screen.dart';
import 'screens/prophets_screen.dart';
import 'screens/settings_favorites_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _BootstrapApp());
}

class _BootstrapApp extends StatefulWidget {
  const _BootstrapApp();

  @override
  State<_BootstrapApp> createState() => _BootstrapAppState();
}

class _BootstrapAppState extends State<_BootstrapApp> {
  final AppState _appState = AppState();
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _appState.init();
      await SakeenahRepository.instance.ensureCoreLoaded();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return MaterialApp(
        title: 'من أقوال الرسول',
        debugShowCheckedModeBanner: false,
        theme: SakeenahTheme.light(),
        darkTheme: SakeenahTheme.dark(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: SakeenahTheme.emerald,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.nights_stay_rounded, color: SakeenahTheme.goldLight, size: 38),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'من أقوال الرسول',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    if (_error != null)
                      Text('حدث خطأ أثناء التحميل: $_error', textAlign: TextAlign.center)
                    else
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.8),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return SakeenahApp(appState: _appState);
  }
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
          title: 'من أقوال الرسول',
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
  final List<Widget?> _tabCache = List<Widget?>.filled(6, null);

  static const _titles = [
    'الرئيسية',
    'الأحاديث الصحيحة',
    'الأدعية المأثورة',
    'الأذكار والسبحة',
    'الفقه والخطب',
    'قصص الأنبياء',
  ];

  Widget _buildTab(int i) {
    return _tabCache[i] ??= switch (i) {
      0 => DashboardScreen(
          appState: widget.appState,
          onNavigateTab: (t) => setState(() => _index = t),
        ),
      1 => HadithScreen(appState: widget.appState),
      2 => DuasScreen(appState: widget.appState),
      3 => AdhkarScreen(appState: widget.appState),
      4 => FiqhScreen(appState: widget.appState),
      _ => ProphetsScreen(appState: widget.appState),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    _buildTab(_index);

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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_titles[_index], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  Text(
                    'من أقوال الرسول • بدون إنترنت',
                    style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6), fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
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
      body: SafeArea(
        child: Stack(
          children: [
            for (int i = 0; i < 6; i++)
              if (_tabCache[i] != null)
                Offstage(
                  offstage: _index != i,
                  child: _tabCache[i]!,
                ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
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
