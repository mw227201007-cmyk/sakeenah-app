import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../widgets/prophet_text.dart';

class FiqhScreen extends StatefulWidget {
  final AppState appState;
  const FiqhScreen({super.key, required this.appState});

  @override
  State<FiqhScreen> createState() => _FiqhScreenState();
}

class _FiqhScreenState extends State<FiqhScreen> {
  int _tab = 0; // 0 = Fiqh rulings, 1 = Friday & Eid Khutab
  final _khutbahSearchCtrl = TextEditingController();
  String _khutbahQuery = '';
  String _khutbahFilter = 'الكل';

  @override
  void dispose() {
    _khutbahSearchCtrl.dispose();
    super.dispose();
  }

  IconData _iconFor(String key) {
    switch (key) {
      case 'mosque':
        return Icons.mosque_rounded;
      case 'star':
        return Icons.auto_awesome_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      case 'pray':
      default:
        return Icons.accessibility_new_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('أحكام فقهية (12)'), icon: Icon(Icons.menu_book_rounded, size: 18)),
              ButtonSegment(value: 1, label: Text('خطب الجمعة والعيد (12)'), icon: Icon(Icons.campaign_rounded, size: 18)),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
        Expanded(
          child: _tab == 0 ? _buildFiqhList(context) : _buildKhutabList(context),
        ),
      ],
    );
  }

  Widget _buildFiqhList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final guide = SakeenahRepository.instance.fiqhGuide;
    if (guide == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      cacheExtent: 600,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary, cs.primary.withValues(alpha: 0.84)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: SakeenahTheme.goldLight, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    guide.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'مرجع مبسّط وموثّق بأدلة القرآن والسنة لأركان الإسلام والإيمان، والوضوء، والغسل، والصلاة، والصيام، والزكاة، والحج، والجنائز.',
                style: TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...guide.sections.map(
          (sec) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_iconFor(sec.icon), color: cs.primary, size: 25),
              ),
              title: Text(sec.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(sec.subtitle, style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.65))),
              ),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _FiqhDetailPage(section: sec, appState: widget.appState),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SakeenahTheme.gold.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SakeenahTheme.gold.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_user_outlined, color: SakeenahTheme.gold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  guide.note,
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: cs.onSurface.withValues(alpha: 0.85)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKhutabList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final all = SakeenahRepository.instance.khutab;
    final normQ = ArabicUtils.normalize(_khutbahQuery);
    final list = all.where((k) {
      if (_khutbahFilter != 'الكل' && k.type != _khutbahFilter) return false;
      if (normQ.isEmpty) return true;
      return k.normalized.contains(normQ);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            controller: _khutbahSearchCtrl,
            onChanged: (v) => setState(() => _khutbahQuery = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في خطب الجمعة والعيدين...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _khutbahQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _khutbahSearchCtrl.clear();
                        setState(() => _khutbahQuery = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Row(
            children: ['الكل', 'جمعة', 'عيد'].map((f) {
              final sel = _khutbahFilter == f;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  selected: sel,
                  label: Text(f == 'الكل' ? 'الكل (${all.length})' : f == 'جمعة' ? 'خطب الجمعة' : 'خطب العيدين'),
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(fontSize: 12.5, color: sel ? cs.onPrimary : cs.onSurface),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _khutbahFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('لا توجد خطب مطابقة لبحثك.'))
              : ListView.builder(
                  cacheExtent: 600,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: list.length,
                  itemBuilder: (_, idx) {
                    final k = list[idx];
                    final isEid = k.type == 'عيد';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: (isEid ? SakeenahTheme.gold : cs.primary).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            isEid ? Icons.celebration_rounded : Icons.campaign_rounded,
                            color: isEid ? SakeenahTheme.gold : cs.primary,
                          ),
                        ),
                        title: Text(k.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            k.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.68)),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _KhutbahDetailPage(item: k, appState: widget.appState),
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

class _KhutbahDetailPage extends StatelessWidget {
  final KhutbahItem item;
  final AppState appState;
  const _KhutbahDetailPage({required this.item, required this.appState});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(item.title, style: const TextStyle(fontSize: 16.5)),
          actions: [
            IconButton(
              tooltip: 'نسخ الخطبة',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(
                  text: '${item.title}\n\nالخطبة الأولى:\n${item.first}\n\nالخطبة الثانية:\n${item.second}',
                ));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ الخطبة كاملة'), duration: Duration(milliseconds: 1400)),
                );
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('الخطبة الأولى', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: cs.primary)),
                    const SizedBox(height: 10),
                    ProphetHighlightedText(
                      item.first,
                      style: TextStyle(fontSize: appState.textScale, height: 2.0, color: cs.onSurface),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('الخطبة الثانية والدعاء', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: cs.primary)),
                    const SizedBox(height: 10),
                    ProphetHighlightedText(
                      item.second,
                      style: TextStyle(fontSize: appState.textScale, height: 2.0, color: cs.onSurface),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FiqhDetailPage extends StatelessWidget {
  final FiqhSection section;
  final AppState appState;
  const _FiqhDetailPage({required this.section, required this.appState});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(section.title, style: const TextStyle(fontSize: 17))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: const Border(right: BorderSide(color: SakeenahTheme.gold, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProphetHighlightedText(
                    section.evidenceText,
                    style: TextStyle(fontSize: appState.textScale, height: 1.9, color: cs.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    section.evidenceSource,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...section.blocks.map(
              (block) => Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        block.heading,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary),
                      ),
                      if (block.note != null && block.note!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: SakeenahTheme.gold.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            block.note!,
                            style: TextStyle(fontSize: 12.2, height: 1.55, color: cs.onSurface.withValues(alpha: 0.85)),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ...block.items.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final it = entry.value;
                        return Padding(
                          padding: EdgeInsets.only(bottom: idx == block.items.length - 1 ? 0 : 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                margin: const EdgeInsets.only(top: 2),
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                alignment: Alignment.center,
                                child: block.type == 'numbered'
                                    ? Text(
                                        '${idx + 1}',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.primary),
                                      )
                                    : Icon(Icons.circle, size: 8, color: cs.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(it.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                    const SizedBox(height: 2),
                                    ProphetHighlightedText(
                                      it.detail,
                                      style: TextStyle(fontSize: 13.5, height: 1.6, color: cs.onSurface.withValues(alpha: 0.82)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
