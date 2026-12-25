import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Renders Arabic Islamic text in Naskh font and highlights mentions of the Prophet ﷺ
/// (رسول الله، النبي، صلى الله عليه وسلم، ﷺ) in a distinct warm gold/emerald color.
class ProphetHighlightedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  const ProphetHighlightedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
  });

  static final RegExp _prophetPattern = RegExp(
    r'(صلى الله عليه وسلم|صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ|ﷺ|رسول الله|رَسُولَ اللَّهِ|رَسُولُ اللَّهِ|النبي|النَّبِيِّ|النَّبِيُّ|نَبِيِّنَا مُحَمَّدٍ)',
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlightColor = isDark ? SakeenahTheme.goldLight : const Color(0xFF9A6B16);

    final baseStyle = (style ?? const TextStyle()).copyWith(
      fontFamily: 'Naskh',
    );

    final matches = _prophetPattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, style: baseStyle, textAlign: textAlign);
    }

    final spans = <TextSpan>[];
    int lastEnd = 0;
    for (final m in matches) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, m.start)));
      }
      spans.add(
        TextSpan(
          text: m.group(0),
          style: TextStyle(
            color: highlightColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      lastEnd = m.end;
    }
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return Text.rich(
      TextSpan(style: baseStyle.copyWith(color: baseStyle.color ?? cs.onSurface), children: spans),
      textAlign: textAlign,
    );
  }
}
