/// Arabic text normalization helpers for diacritic-insensitive offline search.
class ArabicUtils {
  static final RegExp _diacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u200E\u200F\u200B-\u200D\uFEFF]',
  );
  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Normalizes Arabic text for forgiving search:
  /// - Removes tashkeel/diacritics, tatweel, Quranic marks, directional marks
  /// - Unifies Alef forms (أ إ آ ٱ → ا), Hamza carriers (ؤ → و, ئ → ي),
  ///   Taa Marbuta (ة → ه), and Alef Maqsura (ى → ي)
  static String normalize(String input) {
    if (input.isEmpty) return '';
    var s = input.replaceAll(_diacritics, '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
    return s.replaceAll(_multiSpace, ' ').trim().toLowerCase();
  }
}
