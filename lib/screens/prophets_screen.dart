import 'package:flutter/material.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';

class ProphetsScreen extends StatefulWidget {
  final AppState appState;
  const ProphetsScreen({super.key, required this.appState});

  @override
  State<ProphetsScreen> createState() => _ProphetsScreenState();
}

class _ProphetsScreenState extends State<ProphetsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final all = SakeenahRepository.instance.prophetStories;
    final normQ = ArabicUtils.normalize(_query);
    final list = normQ.isEmpty
        ? all
        : all.where((p) => p.normalized.contains(normQ)).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث في قصص الأنبياء الـ 25...',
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
          child: list.isEmpty
              ? const Center(child: Text('لا توجد نتائج مطابقة لبحثك.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: list.length,
                  itemBuilder: (_, idx) {
                    final p = list[idx];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: cs.primary.withValues(alpha: 0.12),
                          child: Text(
                            '${p.order}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              p.title,
                              style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.72)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p.surahs,
                              style: TextStyle(fontSize: 11.5, color: cs.primary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _ProphetDetailPage(
                                story: p,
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

class _ProphetDetailPage extends StatelessWidget {
  final ProphetStory story;
  final AppState appState;
  const _ProphetDetailPage({required this.story, required this.appState});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(story.name, style: const TextStyle(fontSize: 17))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cs.primary, cs.primary.withValues(alpha: 0.85)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'مواضعها في القرآن الكريم: ${story.surahs}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (story.lineage.isNotEmpty) _stageCard(context, 'النسب الشريف', story.lineage),
            if (story.beforeMission.isNotEmpty) _stageCard(context, 'حاله وحال قومه قبل الرسالة', story.beforeMission),
            if (story.revelation.isNotEmpty) _stageCard(context, 'كيف أتته الرسالة والوحي', story.revelation),
            _stageCard(context, 'أثناء الدعوة ومواقف القوم', story.duringMission),
            if (story.afterMission.isNotEmpty) _stageCard(context, 'العاقبة وما بعد الدعوة', story.afterMission),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SakeenahTheme.gold.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SakeenahTheme.gold.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, color: SakeenahTheme.gold, size: 20),
                      SizedBox(width: 8),
                      Text('الدروس والعبر', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    story.lessons,
                    style: TextStyle(fontSize: 13.5, height: 1.7, color: cs.onSurface.withValues(alpha: 0.88)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stageCard(BuildContext context, String heading, String body) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(heading, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: cs.primary)),
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(
                fontFamily: 'Naskh',
                fontSize: appState.textScale,
                height: 1.95,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
