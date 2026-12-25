import 'dart:async';
import 'package:flutter/material.dart';
import '../core/arabic_utils.dart';
import '../data/app_state.dart';
import '../data/repository.dart';
import '../widgets/prophet_text.dart';

class _SearchHit {
  final String section;
  final String title;
  final String text;
  const _SearchHit({required this.section, required this.title, required this.text});
}

void showGlobalSearchSheet(BuildContext context, AppState appState) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _GlobalSearchSheet(appState: appState),
  );
}

class _GlobalSearchSheet extends StatefulWidget {
  final AppState appState;
  const _GlobalSearchSheet({required this.appState});

  @override
  State<_GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<_GlobalSearchSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<_SearchHit> _hits = [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      _runSearch(val.trim());
    });
  }

  Future<void> _runSearch(String q) async {
    setState(() {
      _query = q;
      _searching = q.isNotEmpty;
    });
    if (q.isEmpty) {
      setState(() => _hits = []);
      return;
    }

    final normQ = ArabicUtils.normalize(q);
    final tokens = normQ.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) {
      setState(() {
        _hits = [];
        _searching = false;
      });
      return;
    }

    bool matches(String normText) {
      for (final t in tokens) {
        if (!normText.contains(t)) return false;
      }
      return true;
    }

    final repo = SakeenahRepository.instance;
    final results = <_SearchHit>[];

    // 1. Duas
    for (final c in repo.duaCategories) {
      for (final it in c.items) {
        if (matches(it.normalized)) {
          results.add(_SearchHit(section: 'دعاء', title: it.title ?? c.title, text: it.text));
          if (results.length >= 60) break;
        }
      }
      if (results.length >= 60) break;
    }

    // 2. Adhkar
    for (final c in repo.adhkarCategories) {
      for (final it in c.items) {
        if (matches(it.normalized)) {
          results.add(_SearchHit(section: 'ذكر', title: c.title, text: it.text));
          if (results.length >= 100) break;
        }
      }
      if (results.length >= 100) break;
    }

    // 3. Khutab
    for (final k in repo.khutab) {
      if (matches(k.normalized)) {
        results.add(_SearchHit(section: 'خطبة ${k.type}', title: k.title, text: k.first));
      }
    }

    // 4. Prophets
    for (final p in repo.prophetStories) {
      if (matches(p.normalized)) {
        results.add(_SearchHit(section: 'قصص الأنبياء', title: p.name, text: p.duringMission));
      }
    }

    // 5. Fiqh
    if (repo.fiqhGuide != null) {
      for (final sec in repo.fiqhGuide!.sections) {
        for (final b in sec.blocks) {
          for (final it in b.items) {
            if (matches(ArabicUtils.normalize('${sec.title} ${it.title} ${it.detail}'))) {
              results.add(_SearchHit(section: 'فقه', title: '${sec.title} • ${it.title}', text: it.detail));
            }
          }
        }
      }
    }

    // 6. Loaded Hadiths
    for (final book in repo.allCachedBooks) {
      int added = 0;
      for (final h in book.hadiths) {
        if (matches(ArabicUtils.normalize(h.fullText))) {
          results.add(_SearchHit(
            section: book.meta.shortTitle,
            title: 'حديث #${h.number}',
            text: h.hasSplitIsnad ? h.matnText : h.fullText,
          ));
          added++;
          if (added >= 30) break;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _hits = results;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.96,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'ابحث في جميع الأقسام (أحاديث، أدعية، أذكار، خطب، فقه، أنبياء)...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _ctrl.clear();
                            _runSearch('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      _searching ? 'جاري البحث...' : '${_hits.length} نتيجة في جميع الأقسام',
                      style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65)),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: _query.isEmpty
                  ? const Center(
                      child: Text('اكتب أي كلمة للبحث الفوري في كل أقسام التطبيق'),
                    )
                  : _hits.isEmpty && !_searching
                      ? const Center(child: Text('لا توجد نتائج مطابقة لبحثك.'))
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: _hits.length,
                          itemBuilder: (_, idx) {
                            final hit = _hits[idx];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: cs.primary.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            hit.section,
                                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.primary),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            hit.title,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ProphetHighlightedText(
                                      hit.text,
                                      highlightQuery: _query,
                                      style: TextStyle(
                                        fontSize: (widget.appState.textScale - 1).clamp(15, 24),
                                        height: 1.85,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
