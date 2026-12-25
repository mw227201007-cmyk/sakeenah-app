import '../core/arabic_utils.dart';

class HadithChapter {
  final int id;
  final String title;

  const HadithChapter({required this.id, required this.title});

  factory HadithChapter.fromJson(Map<String, dynamic> j) =>
      HadithChapter(id: (j['id'] as num).toInt(), title: j['t'] as String);
}

class HadithBookMeta {
  final String key;
  final String title;
  final String shortTitle;
  final String author;
  final String grade;
  final String description;
  final int count;
  final int chapterCount;
  final String file;
  final List<HadithChapter> chapters;

  const HadithBookMeta({
    required this.key,
    required this.title,
    required this.shortTitle,
    required this.author,
    required this.grade,
    required this.description,
    required this.count,
    required this.chapterCount,
    required this.file,
    required this.chapters,
  });

  factory HadithBookMeta.fromJson(Map<String, dynamic> j) => HadithBookMeta(
        key: j['key'] as String,
        title: j['title'] as String,
        shortTitle: j['shortTitle'] as String,
        author: j['author'] as String,
        grade: j['grade'] as String,
        description: j['description'] as String,
        count: (j['count'] as num).toInt(),
        chapterCount: (j['chapterCount'] as num).toInt(),
        file: j['file'] as String,
        chapters: (j['chapters'] as List)
            .map((e) => HadithChapter.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class HadithItem {
  final String bookKey;
  final int number;
  final int chapterId;
  final String fullText;
  final int isnadSplit;
  String? _normalized;

  HadithItem({
    required this.bookKey,
    required this.number,
    required this.chapterId,
    required this.fullText,
    required this.isnadSplit,
  });

  bool get hasSplitIsnad => isnadSplit > 0 && isnadSplit < fullText.length - 5;

  String get isnadText => hasSplitIsnad ? fullText.substring(0, isnadSplit).trim() : '';

  String get matnText => hasSplitIsnad ? fullText.substring(isnadSplit).trim() : fullText;

  String get normalized => _normalized ??= ArabicUtils.normalize(fullText);

  String get favKey => 'hadith:$bookKey:$number';
}

class HadithBook {
  final HadithBookMeta meta;
  final Map<int, String> chapterTitles;
  final List<HadithItem> hadiths;

  HadithBook({
    required this.meta,
    required this.chapterTitles,
    required this.hadiths,
  });
}

class DhikrItem {
  final int categoryId;
  final String categoryTitle;
  final int id;
  final String? title;
  final String text;
  final int count;
  final String source;
  final bool isDua;
  String? _normalized;

  DhikrItem({
    required this.categoryId,
    required this.categoryTitle,
    required this.id,
    this.title,
    required this.text,
    required this.count,
    required this.source,
    required this.isDua,
  });

  String get normalized =>
      _normalized ??= ArabicUtils.normalize('${title ?? ''} $text $categoryTitle $source');

  String get favKey => '${isDua ? 'dua' : 'dhikr'}:$categoryId:$id';
  String get counterKey => '$categoryId:$id';
}

class DhikrCategory {
  final int id;
  final String title;
  final String group;
  final int count;
  final List<DhikrItem> items;
  final bool isDua;

  const DhikrCategory({
    required this.id,
    required this.title,
    required this.group,
    required this.count,
    required this.items,
    required this.isDua,
  });

  factory DhikrCategory.fromJson(Map<String, dynamic> j, {required bool isDua}) {
    final cid = (j['id'] as num).toInt();
    final ctitle = j['title'] as String;
    final items = (j['items'] as List).map((e) {
      final m = e as Map<String, dynamic>;
      return DhikrItem(
        categoryId: cid,
        categoryTitle: ctitle,
        id: (m['id'] as num).toInt(),
        title: m['title'] as String?,
        text: m['text'] as String,
        count: (m['count'] as num?)?.toInt() ?? 1,
        source: (m['source'] as String?) ?? '',
        isDua: isDua,
      );
    }).toList();
    return DhikrCategory(
      id: cid,
      title: ctitle,
      group: j['group'] as String,
      count: items.length,
      items: items,
      isDua: isDua,
    );
  }
}

class FiqhItem {
  final String title;
  final String detail;
  const FiqhItem({required this.title, required this.detail});
}

class FiqhBlock {
  final String heading;
  final String type; // 'numbered' or 'list'
  final String? note;
  final List<FiqhItem> items;
  const FiqhBlock({
    required this.heading,
    required this.type,
    this.note,
    required this.items,
  });
}

class FiqhSection {
  final String id;
  final String title;
  final String subtitle;
  final String icon;
  final String evidenceText;
  final String evidenceSource;
  final List<FiqhBlock> blocks;

  const FiqhSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.evidenceText,
    required this.evidenceSource,
    required this.blocks,
  });
}

class FiqhGuide {
  final String title;
  final String note;
  final List<FiqhSection> sections;

  const FiqhGuide({
    required this.title,
    required this.note,
    required this.sections,
  });
}

class ProphetStory {
  final int order;
  final String name;
  final String title;
  final String surahs;
  final String lineage;
  final String beforeMission;
  final String revelation;
  final String duringMission;
  final String afterMission;
  final String lessons;
  String? _normalized;

  ProphetStory({
    required this.order,
    required this.name,
    required this.title,
    required this.surahs,
    required this.lineage,
    required this.beforeMission,
    required this.revelation,
    required this.duringMission,
    required this.afterMission,
    required this.lessons,
  });

  String get normalized => _normalized ??= ArabicUtils.normalize(
      '$name $title $surahs $lineage $beforeMission $revelation $duringMission $afterMission $lessons');
}

class KhutbahItem {
  final int id;
  final String type; // 'جمعة' or 'عيد'
  final String title;
  final String scholar;
  final String summary;
  final String first;
  final String second;
  String? _normalized;

  KhutbahItem({
    required this.id,
    required this.type,
    required this.title,
    required this.scholar,
    required this.summary,
    required this.first,
    required this.second,
  });

  String get normalized =>
      _normalized ??= ArabicUtils.normalize('$type $title $scholar $summary $first $second');
}

