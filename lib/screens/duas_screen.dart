import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';

class DuasScreen extends StatefulWidget {
  final AppState appState;
  const DuasScreen({super.key, required this.appState});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  final _repo = SakeenahRepository.instance;
  final _searchCtrl = TextEditingController();
  String _selectedGroup = 'الكل';
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get _groups {
    final set = <String>{'الكل'};
    for (final c in _repo.duaCategories) {
      set.add(c.group);
    }
    return set.toList();
  }

  void _copyDua(DhikrItem item) {
    final buf = StringBuffer();
    if (item.title != null && item.title!.isNotEmpty) buf.writeln(item.title);
    buf.writeln(item.text);
    if (item.source.isNotEmpty) buf.write('\n— ${item.source}');
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الدعاء والمصدر'),
        duration: Duration(milliseconds: 1400),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final normQ = ArabicUtils.normalize(_query);

    final cats = _repo.duaCategories.where((c) {
      if (_selectedGroup != 'الكل' && c.group != _selectedGroup) return false;
      if (normQ.isEmpty) return true;
      return ArabicUtils.normalize(c.title).contains(normQ) ||
          c.items.any((it) => it.normalized.contains(normQ));
    }).toList();

    final isSearching = normQ.isNotEmpty;
    final matchedItems = <DhikrItem>[];
    if (isSearching) {
      for (final c in cats) {
        for (final it in c.items) {
          if (it.normalized.contains(normQ)) matchedItems.add(it);
        }
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في الأدعية القرآنية والنبوية...',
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
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: _groups.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final g = _groups[idx];
              final sel = g == _selectedGroup;
              return ChoiceChip(
                selected: sel,
                label: Text(g),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: sel ? cs.onPrimary : cs.onSurface,
                ),
                selectedColor: cs.primary,
                showCheckmark: false,
                onSelected: (_) => setState(() => _selectedGroup = g),
              );
            },
          ),
        ),
        Expanded(
          child: isSearching
              ? matchedItems.isEmpty
                  ? const Center(child: Text('لا توجد أدعية مطابقة لبحثك.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: matchedItems.length,
                      itemBuilder: (_, i) => _DuaCard(
                        item: matchedItems[i],
                        appState: widget.appState,
                        onCopy: () => _copyDua(matchedItems[i]),
                      ),
                    )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: cats.length,
                  itemBuilder: (_, i) {
                    final cat = cats[i];
                    final isQuran = cat.id == 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isQuran ? SakeenahTheme.gold.withValues(alpha: 0.6) : cs.outlineVariant.withValues(alpha: 0.7),
                          width: isQuran ? 1.4 : 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isQuran
                                ? SakeenahTheme.gold.withValues(alpha: 0.16)
                                : cs.primary.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isQuran ? Icons.auto_awesome_rounded : Icons.volunteer_activism_rounded,
                            color: isQuran ? SakeenahTheme.gold : cs.primary,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          cat.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        subtitle: Text(
                          '${cat.group} • ${cat.count} ${cat.count == 1 ? 'دعاء' : 'أدعية'}',
                          style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6)),
                        ),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _DuaCategoryPage(
                                category: cat,
                                appState: widget.appState,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DuaCategoryPage extends StatelessWidget {
  final DhikrCategory category;
  final AppState appState;
  const _DuaCategoryPage({required this.category, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(category.title, style: const TextStyle(fontSize: 17)),
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (_, __) => ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            itemCount: category.items.length,
            itemBuilder: (_, idx) {
              final it = category.items[idx];
              return _DuaCard(
                item: it,
                appState: appState,
                onCopy: () {
                  final buf = StringBuffer();
                  if (it.title != null && it.title!.isNotEmpty) buf.writeln(it.title);
                  buf.writeln(it.text);
                  if (it.source.isNotEmpty) buf.write('\n— ${it.source}');
                  Clipboard.setData(ClipboardData(text: buf.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم نسخ الدعاء والمصدر'),
                      duration: Duration(milliseconds: 1400),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DuaCard extends StatelessWidget {
  final DhikrItem item;
  final AppState appState;
  final VoidCallback onCopy;

  const _DuaCard({
    required this.item,
    required this.appState,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isFav = appState.isFavorite(item.favKey);
    final isQuran = item.categoryId == 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.title != null && item.title!.isNotEmpty) ...[
              Text(
                item.title!,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isQuran ? SakeenahTheme.gold : cs.primary,
                ),
              ),
              const SizedBox(height: 8),
            ],
            SelectableText(
              item.text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: appState.textScale + 1,
                height: 2.0,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.source.isNotEmpty)
                  Expanded(
                    child: Text(
                      item.source,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                IconButton(
                  tooltip: 'نسخ الدعاء',
                  icon: const Icon(Icons.copy_rounded, size: 19),
                  onPressed: onCopy,
                ),
                IconButton(
                  tooltip: isFav ? 'إزالة من المفضلة' : 'حفظ في المفضلة',
                  icon: Icon(
                    isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: isFav ? SakeenahTheme.gold : null,
                    size: 20,
                  ),
                  onPressed: () => appState.toggleFavorite(item.favKey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
