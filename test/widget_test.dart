import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah_app/core/arabic_utils.dart';
import 'package:sakeenah_app/data/models.dart';

void main() {
  test('Arabic normalization strips tashkeel and unifies letter forms', () {
    expect(
      ArabicUtils.normalize('إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ'),
      'انما الاعمال بالنيات',
    );
    expect(
      ArabicUtils.normalize('الصَّلَاةُ وَالطَّهَارَةُ'),
      'الصلاه والطهاره',
    );
  });

  test('HadithItem keeps full verbatim text when split', () {
    final h = HadithItem(
      bookKey: 'bukhari',
      number: 1,
      chapterId: 1,
      fullText: 'حَدَّثَنَا الْحُمَيْدِيُّ قَالَ إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
      isnadSplit: 32,
    );
    expect(h.hasSplitIsnad, isTrue);
    expect(h.isnadText.isNotEmpty, isTrue);
    expect(h.matnText.contains('الأَعْمَالُ'), isTrue);
  });
}
