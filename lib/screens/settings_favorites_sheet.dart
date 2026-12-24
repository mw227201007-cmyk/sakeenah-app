import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/repository.dart';

void showFavoritesSheet(BuildContext context, AppState appState) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.94,
        minChildSize: 0.4,
        builder: (_, scrollCtrl) => ListenableBuilder(
          listenable: appState,
          builder: (_, __) {
            final keys = appState.favorites.toList();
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
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    children: [
                      const Icon(Icons.bookmark_rounded, color: SakeenahTheme.gold),
                      const SizedBox(width: 8),
                      Text(
                        'المفضلة (${keys.length})',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: keys.isEmpty
                      ? const Center(
                          child: Text('لم تحفظ أي حديث أو دعاء أو ذكر بعد.'),
                        )
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: keys.length,
                          itemBuilder: (_, idx) {
                            final k = keys[idx];
                            final info = SakeenahRepository.instance.resolveFavorite(k);
                            if (info == null) return const SizedBox.shrink();
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Chip(
                                          label: Text(info['kind'] ?? '', style: const TextStyle(fontSize: 11.5)),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            info['ref'] ?? '',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.copy_rounded, size: 18),
                                          onPressed: () {
                                            Clipboard.setData(ClipboardData(text: info['text'] ?? ''));
                                            ScaffoldMessenger.of(ctx).showSnackBar(
                                              const SnackBar(
                                                content: Text('تم النسخ'),
                                                duration: Duration(milliseconds: 1100),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                          onPressed: () => appState.toggleFavorite(k),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      info['text'] ?? '',
                                      style: TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: (appState.textScale - 1).clamp(16, 26),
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
            );
          },
        ),
      ),
    ),
  );
}

void showSettingsSheet(BuildContext context, AppState appState) {
  showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: appState,
        builder: (_, __) {
          final cs = Theme.of(ctx).colorScheme;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cs.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('الإعدادات والمصادر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('الوضع الليلي'),
                  subtitle: const Text('مريح للعين عند القراءة ليلاً'),
                  secondary: Icon(appState.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                  value: appState.isDarkMode,
                  onChanged: (_) => appState.toggleDarkMode(),
                ),
                const Divider(),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('حجم خط النصوص الشرعية', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('${appState.textScale.round()}'),
                  ],
                ),
                Slider(
                  value: appState.textScale,
                  min: 16,
                  max: 30,
                  divisions: 14,
                  onChanged: appState.setTextScale,
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '«إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى»',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Amiri', fontSize: appState.textScale, height: 1.7),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const Text('المصادر الموثوقة (يعمل بدون إنترنت 100%)', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text(
                  '• الأحاديث النبوية (16,714 حديثاً): صحيح البخاري كاملاً (7,277) وصحيح مسلم كاملاً (7,459) مع كامل السند والمتن، ورياض الصالحين (1,896)، والأربعون النووية (42)، والأربعون القدسية (40) — مصدر النص: مجموعة hadith-json الموثّقة عن موقع sunnah.com.\n'
                  '• الأذكار والأدعية النبوية: كتاب حصن المسلم كاملاً (132 باباً مع التخريج وعدد التكرار).\n'
                  '• الأدعية القرآنية (49 دعاءً): مستخرجة حرفياً من نص القرآن الكريم الموثّق (quran-json / Tanzil) مع اسم السورة ورقم الآية.\n'
                  '• الفقه الميسّر: مبسّط وفق المشهور عند الجمهور مع الإشارة المختصرة لمواضع الخلاف المعتبر.',
                  style: TextStyle(fontSize: 12.8, height: 1.75),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
