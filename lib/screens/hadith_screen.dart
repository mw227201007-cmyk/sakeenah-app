import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/prophet_text.dart';

class HadithScreen extends StatefulWidget {
  final AppState appState;
  const HadithScreen({super.key, required this.appState});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  final _repo = SakeenahRepository.instance;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _selectedBookKey = 'bukhari';
  int? _selectedChapterId;
  bool _searchAllBooks = false;
  bool _loading = true;
  bool _searchingAll = false;
  String _query = '';
  final Set<String> _expandedIsnad = {};

  List<HadithItem> _filtered = [];
  static const int _pageSize = 40;
  int _visibleLimit = _pageSize;

  @override
  void initState() {
    super.initState();
    _loadBook(_selectedBookKey);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBook(String key) async {
    setState(() {
      _loading = true;
      _selectedBookKey = key;
      _selectedChapterId = null;
      _visibleLimit = _pageSize;
    });
    await _repo.loadHadithBook(key);
    if (!mounted) return;
    _applyFilter();
    setState(() => _loading = false);
  }

  Future<void> _toggleSearchAllBooks(bool value) async {
    setState(() => _searchAllBooks = value);
    if (value && _query.isNotEmpty) {
      setState(() => _searchingAll = true);
      await _repo.loadAllBooks();
      if (!mounted) return;
      setState(() => _searchingAll = false);
    }
    _applyFilter();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () async {
      final q = val.trim();
      setState(() {
        _query = q;
        _visibleLimit = _pageSize;
      });
      if (_searchAllBooks && q.isNotEmpty) {
        setState(() => _searchingAll = true);
        await _repo.loadAllBooks();
        if (!mounted) return;
        setState(() => _searchingAll = false);
      }
      _applyFilter();
    });
  }

  static List<int> _searchInIsolate(Map<String, dynamic> args) {
    final texts = args['texts'] as List<String>;
    final numbers = args['numbers'] as List<int>;
    final tokens = args['tokens'] as List<String>;
    final numQ = args['numQ'] as int?;
    final matchedIndices = <int>[];
    for (int i = 0; i < texts.length; i++) {
      if (numQ != null && numbers[i] == numQ) {
        matchedIndices.add(i);
        continue;
      }
      final n = ArabicUtils.normalize(texts[i]);
      bool ok = true;
      for (final tok in tokens) {
        if (!n.contains(tok)) {
          ok = false;
          break;
        }
      }
      if (ok) matchedIndices.add(i);
    }
    return matchedIndices;
  }

  int _searchGen = 0;

  Future<void> _applyFilter() async {
    final gen = ++_searchGen;
    final normQ = ArabicUtils.normalize(_query);
    final numQ = int.tryParse(_query.trim());

    List<HadithItem> source;
    if (_searchAllBooks && normQ.isNotEmpty) {
      source = [
        for (final meta in _repo.hadithBooks)
          if (_repo.getCachedBook(meta.key) != null) ..._repo.getCachedBook(meta.key)!.hadiths,
      ];
    } else {
      final book = _repo.getCachedBook(_selectedBookKey);
      if (book == null) {
        if (mounted) setState(() => _filtered = []);
        return;
      }
      source = _selectedChapterId == null
          ? book.hadiths
          : book.hadiths.where((h) => h.chapterId == _selectedChapterId).toList();
    }

    if (normQ.isEmpty) {
      if (mounted) setState(() => _filtered = source);
      return;
    }

    final tokens = normQ.split(' ').where((t) => t.isNotEmpty).toList();
    final matchedIdx = await compute(_searchInIsolate, {
      'texts': source.map((h) => h.fullText).toList(),
      'numbers': source.map((h) => h.number).toList(),
      'tokens': tokens,
      'numQ': numQ,
    });

    if (!mounted || gen != _searchGen) return;
    setState(() {
      _filtered = [for (final i in matchedIdx) source[i]];
    });
  }

  void _openChapterPicker() {
    final meta = _repo.hadithBooks.firstWhere((b) => b.key == _selectedBookKey);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.4,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'فهرس أبواب ${meta.title} (${meta.chapterCount})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    itemCount: meta.chapters.length + 1,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, idx) {
                      if (idx == 0) {
                        final selected = _selectedChapterId == null;
                        return ListTile(
                          title: const Text('جميع الأبواب', style: TextStyle(fontWeight: FontWeight.w600)),
                          trailing: selected
                              ? Icon(Icons.check_circle, color: Theme.of(ctx).colorScheme.primary)
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _selectedChapterId = null;
                              _visibleLimit = _pageSize;
                            });
                            _applyFilter();
                          },
                        );
                      }
                      final ch = meta.chapters[idx - 1];
                      final selected = _selectedChapterId == ch.id;
                      return ListTile(
                        title: Text(ch.title, style: const TextStyle(fontSize: 14.5)),
                        trailing: selected
                            ? Icon(Icons.check_circle, color: Theme.of(ctx).colorScheme.primary)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _selectedChapterId = ch.id;
                            _visibleLimit = _pageSize;
                          });
                          _applyFilter();
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(label),
        duration: const Duration(milliseconds: 1400),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeMeta = _repo.hadithBooks.firstWhere((b) => b.key == _selectedBookKey);
    final selectedChapterTitle = _selectedChapterId == null
        ? null
        : activeMeta.chapters.where((c) => c.id == _selectedChapterId).firstOrNull?.title;
    final visibleCount = _filtered.length < _visibleLimit ? _filtered.length : _visibleLimit;

    return Column(
      children: [
        // Book selector strip
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: _repo.hadithBooks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final b = _repo.hadithBooks[idx];
              final selected = b.key == _selectedBookKey && !(_searchAllBooks && _query.isNotEmpty);
              return ChoiceChip(
                selected: selected,
                label: Text('${b.shortTitle} (${b.count})'),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? cs.onPrimary : cs.onSurface,
                ),
                selectedColor: cs.primary,
                showCheckmark: false,
                onSelected: (_) {
                  if (_searchAllBooks) setState(() => _searchAllBooks = false);
                  _loadBook(b.key);
                },
              );
            },
          ),
        ),

        // Search input + controls
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث في نص الحديث أو السند أو الرقم (بدون تشكيل)...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
            ),
          ),
        ),

        // Filter row: chapter selector + search all toggle + count
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              if (activeMeta.chapterCount > 1 && !(_searchAllBooks && _query.isNotEmpty))
                Flexible(
                  child: ActionChip(
                    avatar: const Icon(Icons.menu_book_outlined, size: 16),
                    label: Text(
                      selectedChapterTitle ?? 'الأبواب (${activeMeta.chapterCount})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: _openChapterPicker,
                  ),
                ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _searchAllBooks,
                label: const Text('كل الكتب', style: TextStyle(fontSize: 12)),
                onSelected: _toggleSearchAllBooks,
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              Text(
                '${_filtered.length} نتيجة',
                style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65)),
              ),
            ],
          ),
        ),

        // List body
        Expanded(
          child: (_loading || _searchingAll)
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        _searchingAll
                            ? 'جاري تجهيز جميع الكتب الخمسة للبحث (16,714 حديثاً)...'
                            : 'جاري تحميل ${activeMeta.title}...',
                        style: TextStyle(fontSize: 13.5, color: cs.onSurface.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                )
              : _filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.35)),
                            const SizedBox(height: 8),
                            const Text('لا توجد نتائج مطابقة لبحثك.', style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(
                              'جرّب البحث بكلمة أقصر أو فعّل خيار «كل الكتب».',
                              style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                      itemCount: visibleCount + (visibleCount < _filtered.length ? 1 : 0),
                      itemBuilder: (ctx, idx) {
                        if (idx == visibleCount) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.expand_more_rounded),
                              label: Text('عرض المزيد (${_filtered.length - visibleCount} متبقية)'),
                              onPressed: () {
                                setState(() => _visibleLimit += _pageSize);
                              },
                            ),
                          );
                        }
                        final h = _filtered[idx];
                        final book = _repo.getCachedBook(h.bookKey);
                        final chapTitle = book?.chapterTitles[h.chapterId] ?? '';
                        final bookMeta = book?.meta ?? activeMeta;
                        final showIsnad = _expandedIsnad.contains(h.favKey);
                        final isFav = widget.appState.isFavorite(h.favKey);

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Header badges
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: cs.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${bookMeta.shortTitle} • #${h.number}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: cs.primary,
                                        ),
                                      ),
                                    ),
                                    if (h.bookKey == 'bukhari' || h.bookKey == 'muslim')
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: SakeenahTheme.gold.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          'صحيح',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Theme.of(context).brightness == Brightness.dark
                                                ? SakeenahTheme.goldLight
                                                : const Color(0xFF8C6621),
                                          ),
                                        ),
                                      ),
                                    if (chapTitle.isNotEmpty)
                                      Text(
                                        chapTitle,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurface.withValues(alpha: 0.6),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Expanded isnad (if requested)
                                if (h.hasSplitIsnad && showIsnad) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border(
                                        right: BorderSide(color: cs.secondary, width: 3),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'السند (سلسلة الرواة):',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: cs.secondary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        ProphetHighlightedText(
                                          h.isnadText,
                                          highlightQuery: _query,
                                          style: TextStyle(
                                            fontSize: (widget.appState.textScale - 3).clamp(15, 24),
                                            height: 1.75,
                                            color: cs.onSurface.withValues(alpha: 0.85),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                // Matn (or full text when not split)
                                ProphetHighlightedText(
                                  h.hasSplitIsnad ? h.matnText : h.fullText,
                                  highlightQuery: _query,
                                  style: TextStyle(
                                    fontSize: widget.appState.textScale,
                                    height: 1.9,
                                    color: cs.onSurface,
                                  ),
                                ),

                                const SizedBox(height: 8),
                                Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
                                // Action bar
                                Row(
                                  children: [
                                    if (h.hasSplitIsnad)
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        icon: Icon(
                                          showIsnad ? Icons.expand_less_rounded : Icons.account_tree_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          showIsnad ? 'إخفاء السند' : 'عرض السند كاملاً',
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            if (showIsnad) {
                                              _expandedIsnad.remove(h.favKey);
                                            } else {
                                              _expandedIsnad.add(h.favKey);
                                            }
                                          });
                                        },
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          'النص الكامل مع المصدر',
                                          style: TextStyle(fontSize: 11.5, color: cs.onSurface.withValues(alpha: 0.5)),
                                        ),
                                      ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: 'نسخ الحديث',
                                      icon: const Icon(Icons.copy_rounded, size: 19),
                                      onPressed: () => _copyText(
                                        '${h.fullText}\n\n— ${bookMeta.title} (${h.number})',
                                        'تم نسخ الحديث بالسند والمصدر',
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: isFav ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                                      icon: Icon(
                                        isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                        color: isFav ? SakeenahTheme.gold : null,
                                        size: 20,
                                      ),
                                      onPressed: () => widget.appState.toggleFavorite(h.favKey),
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
      ],
    );
  }
}
