import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';

class FiqhScreen extends StatelessWidget {
  final AppState appState;
  const FiqhScreen({super.key, required this.appState});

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
    final cs = Theme.of(context).colorScheme;
    final guide = SakeenahRepository.instance.fiqhGuide;
    if (guide == null) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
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
                  Icon(Icons.menu_book_rounded, color: SakeenahTheme.goldLight, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    guide.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'مرجع مبسّط وموثّق بأدلة القرآن والسنة لأركان الإسلام والإيمان، والوضوء، وأحكام الصلاة وسجود السهو.',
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
                    builder: (_) => _FiqhDetailPage(section: sec, appState: appState),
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
            // Primary scriptural evidence card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border(right: BorderSide(color: SakeenahTheme.gold, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    section.evidenceText,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: appState.textScale,
                      height: 1.9,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    section.evidenceSource,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Content blocks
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
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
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
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: cs.primary,
                                        ),
                                      )
                                    : Icon(Icons.circle, size: 8, color: cs.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      it.title,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      it.detail,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.6,
                                        color: cs.onSurface.withValues(alpha: 0.82),
                                      ),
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
