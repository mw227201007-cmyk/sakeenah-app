import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';

class QuranScreen extends StatefulWidget {
  final AppState appState;
  const QuranScreen({super.key, required this.appState});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  static List<dynamic>? _cachedQuran;
  List<dynamic> _surahs = [];
  bool _loading = true;
  String _query = '';
  int? _lastSurahId;
  String? _lastSurahName;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadQuran();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static List<dynamic> _parseQuran(String raw) => json.decode(raw) as List<dynamic>;

  Future<void> _loadQuran() async {
    final prefs = await SharedPreferences.getInstance();
    _lastSurahId = prefs.getInt('last_quran_surah_id');
    _lastSurahName = prefs.getString('last_quran_surah_name');

    if (_cachedQuran != null) {
      if (mounted) {
        setState(() {
          _surahs = _cachedQuran!;
          _loading = false;
        });
      }
      return;
    }

    final raw = await rootBundle.loadString('assets/data/quran.json');
    final parsed = await compute(_parseQuran, raw);
    _cachedQuran = parsed;
    if (mounted) {
      setState(() {
        _surahs = parsed;
        _loading = false;
      });
    }
  }

  Future<void> _openSurah(Map<String, dynamic> surah) async {
    final prefs = await SharedPreferences.getInstance();
    final id = (surah['id'] as num).toInt();
    final name = surah['name'] as String;
    await prefs.setInt('last_quran_surah_id', id);
    await prefs.setString('last_quran_surah_name', name);
    setState(() {
      _lastSurahId = id;
      _lastSurahName = name;
    });
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SurahReaderPage(surah: surah, appState: widget.appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final normQ = ArabicUtils.normalize(_query);
    final filtered = normQ.isEmpty
        ? _surahs
        : _surahs.where((s) {
            final name = ArabicUtils.normalize(s['name'] as String);
            final idStr = '${s['id']}';
            return name.contains(normQ) || idStr == _query.trim();
          }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('القرآن الكريم')),
        body: SafeArea(
          child: Column(
            children: [
              if (_lastSurahId != null && _lastSurahName != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Card(
                    color: cs.primary.withValues(alpha: 0.1),
                    child: ListTile(
                      leading: Icon(Icons.bookmark_rounded, color: cs.primary),
                      title: Text('متابعة القراءة: سورة $_lastSurahName',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () {
                        final s = _surahs.firstWhere((e) => (e['id'] as num).toInt() == _lastSurahId);
                        _openSurah(s as Map<String, dynamic>);
                      },
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم السورة أو رقمها (1 - 114)...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  cacheExtent: 600,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final s = filtered[idx] as Map<String, dynamic>;
                    final id = (s['id'] as num).toInt();
                    final totalVerses = (s['total_verses'] as num).toInt();
                    final type = (s['type'] as String) == 'meccan' ? 'مكية' : 'مدنية';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cs.primary.withValues(alpha: 0.12),
                          child: Text('$id', style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                        title: Text('سورة ${s['name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        subtitle: Text('$type • $totalVerses آية',
                            style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () => _openSurah(s),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahReaderPage extends StatelessWidget {
  final Map<String, dynamic> surah;
  final AppState appState;
  const _SurahReaderPage({required this.surah, required this.appState});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final verses = surah['verses'] as List<dynamic>;
    final id = (surah['id'] as num).toInt();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('سورة ${surah['name']}', style: const TextStyle(fontSize: 18)),
        ),
        body: SafeArea(
          child: ListView.builder(
            cacheExtent: 600,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: verses.length + (id != 1 && id != 9 ? 1 : 0),
            itemBuilder: (_, idx) {
              if (id != 1 && id != 9 && idx == 0) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Naskh',
                      fontSize: appState.textScale + 3,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                );
              }
              final vIdx = (id != 1 && id != 9) ? idx - 1 : idx;
              final v = verses[vIdx] as Map<String, dynamic>;
              final numV = (v['id'] as num).toInt();
              final text = v['text'] as String;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '$text ﴿$numV﴾',
                        style: TextStyle(
                          fontFamily: 'Naskh',
                          fontSize: appState.textScale + 2,
                          height: 2.05,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'نسخ الآية',
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: '$text ﴿${surah['name']}: $numV﴾'));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('تم نسخ الآية'), duration: Duration(milliseconds: 1100)),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
