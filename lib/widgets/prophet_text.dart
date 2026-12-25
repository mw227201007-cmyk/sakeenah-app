import 'package:flutter/material.dart';
import '../core/arabic_utils.dart';
import '../core/theme.dart';

/// Renders Arabic Islamic text in Naskh font, highlights mentions of the Prophet ﷺ
/// in warm gold, and optionally highlights any live search query matches.
class ProphetHighlightedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final String? highlightQuery;

  const ProphetHighlightedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.highlightQuery,
  });

  static final RegExp _prophetPattern = RegExp(
    r'(صلى الله عليه وسلم|صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ|ﷺ|رسول الله|رَسُولَ اللَّهِ|رَسُولُ اللَّهِ|النبي|النَّبِيِّ|النَّبِيُّ|نَبِيِّنَا مُحَمَّدٍ)',
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prophetColor = isDark ? SakeenahTheme.goldLight : const Color(0xFF9A6B16);
    final searchBg = isDark ? const Color(0xFF5C430D) : const Color(0xFFFFE082);
    final searchFg = isDark ? Colors.white : const Color(0xFF1A1400);

    final baseStyle = (style ?? const TextStyle()).copyWith(
      fontFamily: 'Naskh',
      color: (style?.color) ?? cs.onSurface,
    );

    final qNorm = highlightQuery == null ? '' : ArabicUtils.normalize(highlightQuery!);
    final queryTokens = qNorm.isEmpty
        ? const <String>[]
        : qNorm.split(' ').where((t) => t.isNotEmpty).toList();

    // Fast path when no search query and no prophet mention
    final prophetMatches = _prophetPattern.allMatches(text).toList();
    if (queryTokens.isEmpty && prophetMatches.isEmpty) {
      return Text(text, style: baseStyle, textAlign: textAlign);
    }

    // Build per-character highlight flags: 0 = normal, 1 = prophet, 2 = search match
    final flags = List<int>.filled(text.length, 0);
    for (final m in prophetMatches) {
      for (int i = m.start; i < m.end; i++) {
        flags[i] = 1;
      }
    }

    if (queryTokens.isNotEmpty) {
      // Map normalized indices back to original string indices
      final normBuf = StringBuffer();
      final idxMap = <int>[];
      for (int i = 0; i < text.length; i++) {
        final ch = text.substring(i, i + 1);
        final n = ArabicUtils.normalize(ch);
        if (n.isNotEmpty) {
          normBuf.write(n);
          for (int k = 0; k < n.length; k++) {
            idxMap.add(i);
          }
        }
      }
      final normStr = normBuf.toString();
      for (final tok in queryTokens) {
        int start = 0;
        while (true) {
          final pos = normStr.indexOf(tok, start);
          if (pos == -1) break;
          final endPos = (pos + tok.length - 1).clamp(0, idxMap.length - 1);
          final origStart = idxMap[pos];
          final origEnd = idxMap[endPos];
          for (int i = origStart; i <= origEnd && i < text.length; i++) {
            flags[i] = 2;
          }
          start = pos + tok.length;
        }
      }
    }

    final spans = <TextSpan>[];
    int runStart = 0;
    int currentFlag = flags[0];
    for (int i = 1; i <= text.length; i++) {
      final f = i < text.length ? flags[i] : -1;
      if (f != currentFlag) {
        final chunk = text.substring(runStart, i);
        if (currentFlag == 2) {
          spans.add(TextSpan(
            text: chunk,
            style: TextStyle(backgroundColor: searchBg, color: searchFg, fontWeight: FontWeight.w700),
          ));
        } else if (currentFlag == 1) {
          spans.add(TextSpan(
            text: chunk,
            style: TextStyle(color: prophetColor, fontWeight: FontWeight.w700),
          ));
        } else {
          spans.add(TextSpan(text: chunk));
        }
        runStart = i;
        currentFlag = f;
      }
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      textAlign: textAlign,
    );
  }
}
