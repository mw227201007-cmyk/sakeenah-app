import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';

class AdhkarScreen extends StatefulWidget {
  final AppState appState;
  const AdhkarScreen({super.key, required this.appState});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final _repo = SakeenahRepository.instance;
  final _searchCtrl = TextEditingController();
  int _tab = 0; // 0 = Adhkar list, 1 = Electronic Tasbeeh
  String _query = '';

  static const _quickIds = [1, 2, 3, 27, 129, 130]; // Morning/Evening, Sleep, Wake, After Salah, Istighfar, Tasbeeh

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCategory(DhikrCategory cat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DhikrReaderPage(category: cat, appState: widget.appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('أذكار حصن المسلم'), icon: Icon(Icons.auto_stories_rounded, size: 18)),
              ButtonSegment(value: 1, label: Text('السبحة الإلكترونية'), icon: Icon(Icons.touch_app_rounded, size: 18)),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
        Expanded(
          child: _tab == 0 ? _buildAdhkarList(cs) : _TasbeehView(appState: widget.appState),
        ),
      ],
    );
  }

  Widget _buildAdhkarList(ColorScheme cs) {
    final normQ = ArabicUtils.normalize(_query);
    final allCats = _repo.adhkarCategories;
    final filtered = normQ.isEmpty
        ? allCats
        : allCats
            .where((c) =>
                ArabicUtils.normalize(c.title).contains(normQ) ||
                c.items.any((it) => it.normalized.contains(normQ)))
            .toList();

    final quickCats = normQ.isEmpty
        ? _quickIds
            .map((id) => allCats.where((c) => c.id == id).firstOrNull)
            .whereType<DhikrCategory>()
            .toList()
        : <DhikrCategory>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(
            hintText: 'ابحث في 132 باباً من أذكار حصن المسلم...',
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
        if (quickCats.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('الأذكار اليومية', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: quickCats.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (_, idx) {
              final c = quickCats[idx];
              final done = c.items.where((it) => widget.appState.getDhikrCount(it.counterKey) >= it.count).length;
              final pct = c.items.isEmpty ? 0.0 : done / c.items.length;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openCategory(c),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: idx == 0
                        ? LinearGradient(
                            colors: [cs.primary, cs.primary.withValues(alpha: 0.82)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          )
                        : null,
                    color: idx == 0 ? null : cs.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: idx == 0 ? null : Border.all(color: cs.outlineVariant.withValues(alpha: 0.8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        c.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.3,
                          color: idx == 0 ? cs.onPrimary : cs.onSurface,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 4,
                              backgroundColor: (idx == 0 ? Colors.white : cs.primary).withValues(alpha: 0.2),
                              valueColor: AlwaysStoppedAnimation(idx == 0 ? SakeenahTheme.goldLight : cs.primary),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$done / ${c.count} ذكر',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: idx == 0 ? cs.onPrimary.withValues(alpha: 0.9) : cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Text('جميع أبواب حصن المسلم (${allCats.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
          const SizedBox(height: 8),
        ] else
          const SizedBox(height: 10),
        ...filtered.map((c) {
          final done = c.items.where((it) => widget.appState.getDhikrCount(it.counterKey) >= it.count).length;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: done == c.count && c.count > 0
                    ? cs.primary
                    : cs.primary.withValues(alpha: 0.12),
                child: done == c.count && c.count > 0
                    ? Icon(Icons.check_rounded, size: 18, color: cs.onPrimary)
                    : Text(
                        '${c.id}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary),
                      ),
              ),
              title: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              subtitle: Text('${c.group} • ${c.count} ${c.count == 1 ? 'ذكر' : 'أذكار'}',
                  style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () => _openCategory(c),
            ),
          );
        }),
      ],
    );
  }
}

class _DhikrReaderPage extends StatelessWidget {
  final DhikrCategory category;
  final AppState appState;
  const _DhikrReaderPage({required this.category, required this.appState});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(category.title, style: const TextStyle(fontSize: 16.5)),
          actions: [
            IconButton(
              tooltip: 'إعادة تعيين عدّاد اليوم',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                appState.resetDhikrCategory(category.items.map((e) => e.counterKey));
              },
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (_, __) {
            final doneAll = category.items
                .where((it) => appState.getDhikrCount(it.counterKey) >= it.count)
                .length;
            return Column(
              children: [
                LinearProgressIndicator(
                  value: category.items.isEmpty ? 0 : doneAll / category.items.length,
                  minHeight: 4,
                  valueColor: AlwaysStoppedAnimation(cs.primary),
                  backgroundColor: cs.primary.withValues(alpha: 0.14),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        'الإنجاز اليومي: $doneAll من ${category.count}',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: cs.primary),
                      ),
                      const Spacer(),
                      Text(
                        'اضغط على البطاقة للعدّ',
                        style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.55)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                    itemCount: category.items.length,
                    itemBuilder: (_, idx) {
                      final it = category.items[idx];
                      final cur = appState.getDhikrCount(it.counterKey);
                      final completed = cur >= it.count;
                      final isFav = appState.isFavorite(it.favKey);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: completed ? cs.primary.withValues(alpha: 0.08) : cs.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: completed ? cs.primary.withValues(alpha: 0.45) : cs.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            if (!completed) {
                              HapticFeedback.lightImpact();
                              appState.incrementDhikr(it.counterKey, it.count);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  it.text,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: appState.textScale,
                                    height: 1.95,
                                    color: cs.onSurface,
                                  ),
                                ),
                                if (it.source.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'المصدر: ${it.source}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: cs.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: completed ? cs.primary : cs.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            completed ? Icons.check_circle_rounded : Icons.touch_app_rounded,
                                            size: 16,
                                            color: completed ? cs.onPrimary : cs.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            completed ? 'أتممت (${it.count})' : '$cur / ${it.count}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: completed ? cs.onPrimary : cs.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.copy_rounded, size: 19),
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: it.text));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('تم نسخ الذكر'),
                                            duration: Duration(milliseconds: 1200),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                        color: isFav ? SakeenahTheme.gold : null,
                                        size: 20,
                                      ),
                                      onPressed: () => appState.toggleFavorite(it.favKey),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TasbeehView extends StatefulWidget {
  final AppState appState;
  const _TasbeehView({required this.appState});

  @override
  State<_TasbeehView> createState() => _TasbeehViewState();
}

class _TasbeehViewState extends State<_TasbeehView> {
  double _scale = 1.0;

  void _tap() {
    HapticFeedback.lightImpact();
    widget.appState.incrementTasbeeh();
    setState(() => _scale = 0.94);
    Future.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _scale = 1.0);
    });
  }

  void _addCustom() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة ذكر خاص', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'اكتب الذكر هنا...'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isNotEmpty) {
                  widget.appState.addCustomTasbeehPhrase(ctrl.text);
                }
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final st = widget.appState;
    final allPhrases = [...AppState.defaultTasbeehPhrases, ...st.customTasbeehPhrases];
    final progress = st.tasbeehTarget == 0
        ? (st.tasbeehCount % 100) / 100.0
        : (st.tasbeehCount / st.tasbeehTarget).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Phrase selector
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allPhrases.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              if (idx == allPhrases.length) {
                return ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('إضافة ذكر', style: TextStyle(fontSize: 12.5)),
                  onPressed: _addCustom,
                );
              }
              final p = allPhrases[idx];
              final sel = p == st.tasbeehPhrase;
              return ChoiceChip(
                selected: sel,
                label: Text(p, style: const TextStyle(fontFamily: 'Amiri', fontSize: 15)),
                selectedColor: cs.primary,
                labelStyle: TextStyle(color: sel ? cs.onPrimary : cs.onSurface),
                showCheckmark: false,
                onSelected: (_) => st.setTasbeehPhrase(p),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // Selected phrase display
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Text(
              st.tasbeehPhrase,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 26,
                height: 1.6,
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Big tactile circular counter
        Center(
          child: GestureDetector(
            onTap: _tap,
            child: AnimatedScale(
              scale: _scale,
              duration: const Duration(milliseconds: 90),
              child: SizedBox(
                width: 230,
                height: 230,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 230,
                      height: 230,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: cs.primary.withValues(alpha: 0.14),
                        valueColor: AlwaysStoppedAnimation(
                          st.tasbeehTarget > 0 && st.tasbeehCount >= st.tasbeehTarget
                              ? SakeenahTheme.gold
                              : cs.primary,
                        ),
                      ),
                    ),
                    Container(
                      width: 194,
                      height: 194,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cs.surface,
                        boxShadow: [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.14),
                            blurRadius: 22,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${st.tasbeehCount}',
                            style: TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          Text(
                            st.tasbeehTarget == 0 ? 'عدّ مفتوح' : 'من ${st.tasbeehTarget}',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Target selector
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [33, 99, 100, 0].map((t) {
            final sel = st.tasbeehTarget == t;
            return ChoiceChip(
              selected: sel,
              label: Text(t == 0 ? 'مفتوح' : '$t'),
              showCheckmark: false,
              onSelected: (_) => st.setTasbeehTarget(t),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Footer total & reset
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(
              avatar: Icon(Icons.insights_rounded, size: 16, color: cs.primary),
              label: Text('الإجمالي المحفوظ: ${st.tasbeehTotal}'),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('تصفير العدّاد'),
              onPressed: st.resetTasbeeh,
            ),
          ],
        ),
      ],
    );
  }
}
