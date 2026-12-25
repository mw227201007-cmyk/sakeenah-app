/// Fast single-pass Arabic text normalization helpers for diacritic-insensitive offline search.
class ArabicUtils {
  /// Normalizes Arabic text in a single pass over UTF-16 code units:
  /// - Removes tashkeel/diacritics, tatweel (0640), Quranic marks, directional marks
  /// - Unifies Alef forms (أ إ آ ٱ → ا), Hamza carriers (ؤ → و, ئ → ي),
  ///   Taa Marbuta (ة → ه), and Alef Maqsura (ى → ي)
  static String normalize(String input) {
    if (input.isEmpty) return '';
    final sb = StringBuffer();
    bool lastWasSpace = true;

    for (int i = 0; i < input.length; i++) {
      final c = input.codeUnitAt(i);

      // Skip Arabic diacritics, tatweel, Quranic annotation marks, directional/BOM marks
      if ((c >= 0x0610 && c <= 0x061A) ||
          (c >= 0x064B && c <= 0x065F) ||
          c == 0x0670 ||
          (c >= 0x06D6 && c <= 0x06ED) ||
          c == 0x0640 ||
          c == 0x200E ||
          c == 0x200F ||
          (c >= 0x200B && c <= 0x200D) ||
          c == 0xFEFF) {
        continue;
      }

      // Collapse whitespace
      if (c == 0x20 || c == 0x0A || c == 0x0D || c == 0x09) {
        if (!lastWasSpace) {
          sb.writeCharCode(0x20);
          lastWasSpace = true;
        }
        continue;
      }
      lastWasSpace = false;

      // Unify Alef forms: أ (0623), إ (0625), آ (0622), ٱ (0671) -> ا (0627)
      if (c == 0x0623 || c == 0x0625 || c == 0x0622 || c == 0x0671) {
        sb.writeCharCode(0x0627);
      } else if (c == 0x0624) {
        // ؤ -> و
        sb.writeCharCode(0x0648);
      } else if (c == 0x0626 || c == 0x0649) {
        // ئ (0626), ى (0649) -> ي (064A)
        sb.writeCharCode(0x064A);
      } else if (c == 0x0629) {
        // ة -> ه (0647)
        sb.writeCharCode(0x0647);
      } else if (c >= 0x41 && c <= 0x5A) {
        // ASCII A-Z -> a-z
        sb.writeCharCode(c + 32);
      } else {
        sb.writeCharCode(c);
      }
    }

    final res = sb.toString();
    if (res.endsWith(' ')) {
      return res.substring(0, res.length - 1);
    }
    return res;
  }
}
