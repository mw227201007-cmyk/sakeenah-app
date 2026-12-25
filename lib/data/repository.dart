import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'models.dart';

/// Offline repository reading bundled JSON and gzipped JSON assets.
class SakeenahRepository {
  SakeenahRepository._();
  static final SakeenahRepository instance = SakeenahRepository._();

  int totalHadithsCount = 0;
  List<HadithBookMeta> hadithBooks = [];
  final Map<String, HadithBook> _loadedBooks = {};

  List<DhikrCategory> adhkarCategories = [];
  List<DhikrCategory> duaCategories = [];
  FiqhGuide? fiqhGuide;
  List<ProphetStory> prophetStories = [];
  List<KhutbahItem> khutab = [];

  bool _coreLoaded = false;

  Future<void> ensureCoreLoaded() async {
    if (_coreLoaded) return;

    final results = await Future.wait([
      rootBundle.loadString('assets/data/hadith_index.json'),
      rootBundle.loadString('assets/data/adhkar.json'),
      rootBundle.loadString('assets/data/duas.json'),
      rootBundle.loadString('assets/data/fiqh_guide.json'),
      rootBundle.loadString('assets/data/prophets_stories.json'),
      rootBundle.loadString('assets/data/khutab.json'),
    ]);

    final indexMap = json.decode(results[0]) as Map<String, dynamic>;
    totalHadithsCount = (indexMap['total'] as num).toInt();
    hadithBooks = (indexMap['books'] as List)
        .map((e) => HadithBookMeta.fromJson(e as Map<String, dynamic>))
        .toList();

    adhkarCategories = (json.decode(results[1]) as List)
        .map((e) => DhikrCategory.fromJson(e as Map<String, dynamic>, isDua: false))
        .toList();

    duaCategories = (json.decode(results[2]) as List)
        .map((e) => DhikrCategory.fromJson(e as Map<String, dynamic>, isDua: true))
        .toList();

    final fg = json.decode(results[3]) as Map<String, dynamic>;
    fiqhGuide = FiqhGuide(
      title: fg['title'] as String,
      note: fg['note'] as String,
      sections: (fg['sections'] as List).map((s) {
        final sm = s as Map<String, dynamic>;
        final ev = sm['evidence'] as Map<String, dynamic>;
        return FiqhSection(
          id: sm['id'] as String,
          title: sm['title'] as String,
          subtitle: sm['subtitle'] as String,
          icon: sm['icon'] as String,
          evidenceText: ev['text'] as String,
          evidenceSource: ev['source'] as String,
          blocks: (sm['blocks'] as List).map((b) {
            final bm = b as Map<String, dynamic>;
            return FiqhBlock(
              heading: bm['heading'] as String,
              type: bm['type'] as String,
              note: bm['note'] as String?,
              items: (bm['items'] as List).map((it) {
                final im = it as Map<String, dynamic>;
                return FiqhItem(
                  title: im['title'] as String,
                  detail: im['detail'] as String,
                );
              }).toList(),
            );
          }).toList(),
        );
      }).toList(),
    );

    prophetStories = (json.decode(results[4]) as List).map((e) {
      final m = e as Map<String, dynamic>;
      return ProphetStory(
        order: (m['order'] as num).toInt(),
        name: m['name'] as String,
        title: m['title'] as String,
        surahs: m['surahs'] as String,
        lineage: (m['lineage'] as String?) ?? '',
        beforeMission: (m['before_mission'] as String?) ?? '',
        revelation: (m['revelation'] as String?) ?? '',
        duringMission: (m['during_mission'] as String?) ?? (m['summary'] as String? ?? ''),
        afterMission: (m['after_mission'] as String?) ?? '',
        lessons: m['lessons'] as String,
      );
    }).toList();

    khutab = (json.decode(results[5]) as List).map((e) {
      final m = e as Map<String, dynamic>;
      return KhutbahItem(
        id: (m['id'] as num).toInt(),
        type: m['type'] as String,
        title: m['title'] as String,
        scholar: (m['scholar'] as String?) ?? '',
        summary: m['summary'] as String,
        first: m['first'] as String,
        second: m['second'] as String,
      );
    }).toList();

    _coreLoaded = true;
  }

  static Map<String, dynamic> _decodeJsonString(String raw) {
    return json.decode(raw) as Map<String, dynamic>;
  }

  Future<HadithBook> loadHadithBook(String bookKey) async {
    final cached = _loadedBooks[bookKey];
    if (cached != null) return cached;

    final meta = hadithBooks.firstWhere((b) => b.key == bookKey);
    final raw = await rootBundle.loadString(meta.file);

    // Parse off the UI thread so loading Sahih al-Bukhari (7,277 hadiths) stays buttery smooth.
    final parsed = await compute(_decodeJsonString, raw);

    final chapterTitles = <int, String>{
      for (final c in meta.chapters) c.id: c.title,
    };

    final rawHadiths = parsed['hadiths'] as List;
    final items = rawHadiths.map((e) {
      final m = e as Map<String, dynamic>;
      return HadithItem(
        bookKey: bookKey,
        number: (m['n'] as num).toInt(),
        chapterId: (m['c'] as num).toInt(),
        fullText: m['t'] as String,
        isnadSplit: (m['s'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    final book = HadithBook(
      meta: meta,
      chapterTitles: chapterTitles,
      hadiths: items,
    );
    _loadedBooks[bookKey] = book;
    return book;
  }

  HadithBook? getCachedBook(String key) => _loadedBooks[key];

  List<HadithBook> get allCachedBooks => _loadedBooks.values.toList();

  Future<List<HadithBook>> loadAllBooks() async {
    for (final m in hadithBooks) {
      if (!_loadedBooks.containsKey(m.key)) {
        await loadHadithBook(m.key);
      }
    }
    return hadithBooks.map((m) => _loadedBooks[m.key]!).toList();
  }

  /// Resolves a favorited key back to display text for the Favorites sheet.
  Map<String, String>? resolveFavorite(String favKey) {
    final parts = favKey.split(':');
    if (parts.length < 3) return null;
    final kind = parts[0];
    if (kind == 'hadith') {
      final bookKey = parts[1];
      final num = int.tryParse(parts[2]);
      final book = _loadedBooks[bookKey];
      if (book == null || num == null) {
        final meta = hadithBooks.where((b) => b.key == bookKey).firstOrNull;
        return {
          'kind': 'حديث',
          'ref': '${meta?.shortTitle ?? bookKey} — حديث #$num',
          'text': 'افتح كتاب ${meta?.shortTitle ?? bookKey} لتحميل النص الكامل.',
        };
      }
      final h = book.hadiths.where((e) => e.number == num).firstOrNull;
      if (h == null) return null;
      return {
        'kind': 'حديث',
        'ref': '${book.meta.shortTitle} — حديث #${h.number}',
        'text': h.matnText,
      };
    } else if (kind == 'dua' || kind == 'dhikr') {
      final cid = int.tryParse(parts[1]);
      final iid = int.tryParse(parts[2]);
      final cats = kind == 'dua' ? duaCategories : adhkarCategories;
      final cat = cats.where((c) => c.id == cid).firstOrNull;
      final item = cat?.items.where((it) => it.id == iid).firstOrNull;
      if (item == null) return null;
      return {
        'kind': kind == 'dua' ? 'دعاء' : 'ذكر',
        'ref': item.title ?? item.categoryTitle,
        'text': item.text,
        'source': item.source,
      };
    }
    return null;
  }
}
