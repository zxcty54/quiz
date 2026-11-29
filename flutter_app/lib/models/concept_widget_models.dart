/// Shared models for the two concept widgets: Confusion Buster ("X vs Y") and
/// Trap to Truth ("trap question, then the topic").
///
/// Both live in `zxcty54/content_base` as one JSON file per subtopic, indexed by
/// a bundled `subjects.json`. The two shapes differ enough to keep separate
/// classes, but the header, the MCQ and the language switch are identical, so
/// those are shared here.
///
/// Nothing in this file imports Flutter: it is plain parsing, which keeps it
/// testable and free of the deprecated material import the rest of the app is
/// slowly moving away from.
library;

/// Which of the two widgets a screen, index or progress key belongs to.
enum ConceptWidgetKind {
  confusionBuster(
    id: 'cb',
    folder: 'confusion_busters',
    indexAsset: 'assets/data/confusion_buster_index.json',
    labelEn: 'Confusion Buster',
    labelHi: 'कंफ्यूजन बस्टर',
  ),
  trapToTruth(
    id: 'ttt',
    folder: 'trap_to_truth',
    indexAsset: 'assets/data/trap_to_truth_index.json',
    labelEn: 'Trap to Truth',
    labelHi: 'ट्रैप टू ट्रुथ',
  );

  const ConceptWidgetKind({
    required this.id,
    required this.folder,
    required this.indexAsset,
    required this.labelEn,
    required this.labelHi,
  });

  /// Short stable prefix used in cache and progress keys.
  final String id;

  /// Folder inside the content repository.
  final String folder;

  /// Bundled `subjects.json` copy shipped inside the APK.
  final String indexAsset;

  final String labelEn;
  final String labelHi;

  String label(ConceptLanguage language) =>
      language == ConceptLanguage.hi ? labelHi : labelEn;
}

/// The prose of these widgets is English-only in the source data; only titles,
/// questions and options are bilingual. So the toggle switches those and leaves
/// the teaching text alone, which is why this is a two-value switch rather than
/// a full translation layer.
enum ConceptLanguage {
  en(code: 'en'),
  hi(code: 'hi');

  const ConceptLanguage({required this.code});

  final String code;

  static ConceptLanguage fromCode(String? code) =>
      code == hi.code ? hi : en;

  ConceptLanguage get other =>
      this == en ? hi : en;
}

String _text(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value is String ? value.trim() : '';
}

List<String> _textList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) return const <String>[];
  return value
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

int _int(Map<String, dynamic> json, String key, {int fallback = 0}) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

List<Map<String, dynamic>> _objects(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) return const <Map<String, dynamic>>[];
  return value
      .whereType<Map>()
      .map((item) => item.map((k, v) => MapEntry(k.toString(), v)))
      .toList(growable: false);
}

String _collapse(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

/// The exact sentences the old template generator emitted. Content no longer
/// contains them, but matching them precisely costs nothing and keeps a future
/// regeneration from quietly shipping the same filler again.
const List<String> _boilerplateTails = <String>[
  'Together, these points connect the definition to the practical decision or '
      'consequence that follows.',
  'This helps distinguish similar economic terms and anticipate who gains, who '
      'pays or what changes next.',
  'Together, these ideas connect the geographical process to the places and '
      'patterns people observe.',
  'Use the cause, location or reference point to distinguish nearby terms and '
      'anticipate what changes next.',
];

/// The first sentence of a teaching line, for screens that celebrate with one
/// idea instead of a whole paragraph. Ends at a full stop, danda, exclamation
/// or question mark that is followed by a space, so "R.H. Whittaker" and
/// "(…rakhta hai!)" stay inside their sentence.
String firstSentence(String text) {
  final collapsed = _collapse(text);
  for (int i = 0; i < collapsed.length; i++) {
    final char = collapsed[i];
    final ends = char == '.' || char == '।' || char == '!' || char == '?';
    final followedBySpace = i + 1 < collapsed.length && collapsed[i + 1] == ' ';
    if (ends && followedBySpace) return collapsed.substring(0, i + 1).trim();
  }
  return collapsed;
}

/// Drops the placeholder suffix the old generator left in headings, so
/// "Procurement and the connected idea" reads as "Procurement".
String cleanHeading(String heading) {
  var text = _collapse(heading);
  final suffix = ' and the connected idea';
  if (text.toLowerCase().endsWith(suffix)) {
    text = text.substring(0, text.length - suffix.length).trim();
  }
  return text.isEmpty ? _collapse(heading) : text;
}

/// Removes known filler sentences from a teaching body. Exact matches only, so
/// real prose is never altered.
String stripBoilerplate(String body) {
  var text = _collapse(body);
  for (final filler in _boilerplateTails) {
    text = text.replaceAll(filler, '');
  }
  return _collapse(text);
}

/// One multiple-choice question. `answer` is a zero-based index into both option
/// lists, which are already shuffled by the content generator, so the app never
/// re-orders them.
class ConceptMcq {
  const ConceptMcq({
    required this.pId,
    required this.questionEn,
    required this.questionHi,
    required this.optionsEn,
    required this.optionsHi,
    required this.answer,
    required this.explanation,
    required this.topicTag,
  });

  factory ConceptMcq.fromJson(Map<String, dynamic> json) {
    final optionsEn = _textList(json, 'oe');
    final optionsHi = _textList(json, 'oh');
    final raw = _int(json, 'a', fallback: 0);
    return ConceptMcq(
      pId: _text(json, 'p_id'),
      questionEn: _text(json, 'qe'),
      questionHi: _text(json, 'qh'),
      // Four options on both sides is what makes the language switch safe; a
      // short list falls back to English rather than showing blank rows.
      optionsEn: optionsEn,
      optionsHi: optionsHi.length == optionsEn.length ? optionsHi : optionsEn,
      answer: raw >= 0 && raw < optionsEn.length ? raw : 0,
      explanation: _text(json, 'e'),
      topicTag: _text(json, 'topic_tag'),
    );
  }

  static List<ConceptMcq> listFrom(Map<String, dynamic> json, String key) =>
      _objects(json, key).map(ConceptMcq.fromJson).toList(growable: false);

  /// A unique, stable key. The content generator guarantees one per question
  /// across both widgets, which is what makes it safe to remember a reveal
  /// without colliding between screens.
  final String pId;
  final String questionEn;
  final String questionHi;
  final List<String> optionsEn;
  final List<String> optionsHi;
  final int answer;
  final String explanation;
  final String topicTag;

  bool get isValid => pId.isNotEmpty && questionEn.isNotEmpty && optionsEn.length >= 2;

  String question(ConceptLanguage language) => language == ConceptLanguage.hi &&
          questionHi.isNotEmpty
      ? questionHi
      : questionEn;

  List<String> options(ConceptLanguage language) =>
      language == ConceptLanguage.hi ? optionsHi : optionsEn;

  String get correctOption =>
      answer < optionsEn.length ? optionsEn[answer] : '';
}

/// Fields every subtopic file carries, in both widgets.
class ConceptHeader {
  const ConceptHeader({
    required this.id,
    required this.subject,
    required this.chapterNo,
    required this.chapterSlug,
    required this.chapterTitleEn,
    required this.chapterTitleHi,
    required this.subtopicNo,
    required this.slug,
    required this.titleEn,
    required this.titleHi,
    required this.estimatedMinutes,
    required this.examTags,
    required this.topicTag,
  });

  factory ConceptHeader.fromJson(Map<String, dynamic> json) => ConceptHeader(
        id: _text(json, 'id'),
        subject: _text(json, 'subject'),
        chapterNo: _int(json, 'chapter_no'),
        chapterSlug: _text(json, 'chapter_slug'),
        chapterTitleEn: _text(json, 'chapter_title_en'),
        chapterTitleHi: _text(json, 'chapter_title_hi'),
        subtopicNo: _int(json, 'subtopic_no'),
        slug: _text(json, 'slug'),
        titleEn: _text(json, 'title_en'),
        titleHi: _text(json, 'title_hi'),
        estimatedMinutes: _int(json, 'estimated_minutes', fallback: 5),
        examTags: _textList(json, 'exam_tags'),
        topicTag: _text(json, 'topic_tag'),
      );

  final String id;
  final String subject;
  final int chapterNo;
  final String chapterSlug;
  final String chapterTitleEn;
  final String chapterTitleHi;
  final int subtopicNo;
  final String slug;
  final String titleEn;
  final String titleHi;
  final int estimatedMinutes;
  final List<String> examTags;
  final String topicTag;

  String title(ConceptLanguage language) =>
      language == ConceptLanguage.hi && titleHi.isNotEmpty ? titleHi : titleEn;

  String chapterTitle(ConceptLanguage language) =>
      language == ConceptLanguage.hi && chapterTitleHi.isNotEmpty
          ? chapterTitleHi
          : chapterTitleEn;
}

/// One row of the Confusion Buster comparison table.
class ComparisonRow {
  const ComparisonRow({required this.criteria, required this.a, required this.b});

  factory ComparisonRow.fromJson(Map<String, dynamic> json) => ComparisonRow(
        criteria: _text(json, 'criteria'),
        a: _text(json, 'a'),
        b: _text(json, 'b'),
      );

  final String criteria;
  final String a;
  final String b;

  bool get isValid => criteria.isNotEmpty && (a.isNotEmpty || b.isNotEmpty);
}

/// A titled paragraph of the Trap to Truth explanation.
class CorePoint {
  const CorePoint({required this.heading, required this.body});

  factory CorePoint.fromJson(Map<String, dynamic> json) => CorePoint(
        heading: cleanHeading(_text(json, 'heading')),
        body: stripBoilerplate(_text(json, 'body')),
      );

  final String heading;
  final String body;

  bool get isValid => heading.isNotEmpty || body.isNotEmpty;
}

/// The three-column recall table of a Trap to Truth topic.
class QuickTable {
  const QuickTable({required this.headers, required this.rows});

  factory QuickTable.fromJson(Map<String, dynamic> json) {
    final rows = <List<String>>[];
    final raw = json['rows'];
    if (raw is List) {
      for (final row in raw) {
        if (row is! List) continue;
        rows.add(row.map((cell) => cell is String ? cell.trim() : '$cell').toList());
      }
    }
    return QuickTable(headers: _textList(json, 'headers'), rows: rows);
  }

  final List<String> headers;
  final List<List<String>> rows;

  bool get isValid => headers.isNotEmpty && rows.isNotEmpty;
}

/// The teaching half of a Trap to Truth topic.
class TruthTheory {
  const TruthTheory({
    required this.hook,
    required this.whyStudentsFail,
    required this.corePoints,
    required this.quickTable,
    required this.goldenRules,
  });

  factory TruthTheory.fromJson(Map<String, dynamic> json) => TruthTheory(
        hook: _text(json, 'hook'),
        whyStudentsFail: _text(json, 'why_students_fail'),
        corePoints: _objects(json, 'core_points')
            .map(CorePoint.fromJson)
            .where((point) => point.isValid)
            .toList(growable: false),
        quickTable: QuickTable.fromJson(
          (json['quick_table'] is Map)
              ? (json['quick_table'] as Map).map((k, v) => MapEntry(k.toString(), v))
              : const <String, dynamic>{},
        ),
        goldenRules: _textList(json, 'golden_rules'),
      );

  final String hook;
  final String whyStudentsFail;
  final List<CorePoint> corePoints;
  final QuickTable quickTable;
  final List<String> goldenRules;
}

/// A Confusion Buster subtopic: a pair of easily confused ideas, a comparison
/// table, the exceptions worth memorising and ten drill questions.
class ConfusionBuster {
  const ConfusionBuster({
    required this.header,
    required this.pairAEn,
    required this.pairAHi,
    required this.pairBEn,
    required this.pairBHi,
    required this.quickAnchor,
    required this.comparisonRows,
    required this.exceptionAlerts,
    required this.drillMcqs,
  });

  factory ConfusionBuster.fromJson(Map<String, dynamic> json) {
    final anchor = _text(json, 'quick_anchor');
    // The old generator copied quick_anchor into the first alert verbatim; two
    // identical blocks on one screen read as a bug, so exact repeats go.
    final alerts = <String>[];
    final seen = <String>{_collapse(anchor).toLowerCase()};
    for (final alert in _textList(json, 'exception_alerts')) {
      final key = _collapse(alert).toLowerCase();
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      alerts.add(alert);
    }
    return ConfusionBuster(
      header: ConceptHeader.fromJson(json),
      pairAEn: _text(json, 'pair_a_en'),
      pairAHi: _text(json, 'pair_a_hi'),
      pairBEn: _text(json, 'pair_b_en'),
      pairBHi: _text(json, 'pair_b_hi'),
      quickAnchor: anchor,
      comparisonRows: _objects(json, 'comparison_rows')
          .map(ComparisonRow.fromJson)
          .where((row) => row.isValid)
          .toList(growable: false),
      exceptionAlerts: alerts,
      drillMcqs: ConceptMcq.listFrom(json, 'drill_mcqs')
          .where((question) => question.isValid)
          .toList(growable: false),
    );
  }

  final ConceptHeader header;
  final String pairAEn;
  final String pairAHi;
  final String pairBEn;
  final String pairBHi;
  final String quickAnchor;
  final List<ComparisonRow> comparisonRows;
  final List<String> exceptionAlerts;
  final List<ConceptMcq> drillMcqs;

  String pairA(ConceptLanguage language) =>
      language == ConceptLanguage.hi && pairAHi.isNotEmpty ? pairAHi : pairAEn;

  String pairB(ConceptLanguage language) =>
      language == ConceptLanguage.hi && pairBHi.isNotEmpty ? pairBHi : pairBEn;

  bool get isEmpty => drillMcqs.isEmpty && comparisonRows.isEmpty;
}

/// A Trap to Truth subtopic: two trap questions first, then the explanation,
/// then eight rapid-fire recall questions.
class TrapToTruth {
  const TrapToTruth({
    required this.header,
    required this.trapQuestions,
    required this.truthTheory,
    required this.rapidMcqs,
  });

  factory TrapToTruth.fromJson(Map<String, dynamic> json) {
    final theory = TruthTheory.fromJson(
      (json['truth_theory'] is Map)
          ? (json['truth_theory'] as Map).map((k, v) => MapEntry(k.toString(), v))
          : const <String, dynamic>{},
    );
    // If the explanation ever repeats the hook word for word, show it once.
    var whyFail = theory.whyStudentsFail;
    if (whyFail.isNotEmpty && _collapse(whyFail) == _collapse(theory.hook)) {
      whyFail = '';
    }
    return TrapToTruth(
      header: ConceptHeader.fromJson(json),
      trapQuestions: ConceptMcq.listFrom(json, 'trap_questions')
          .where((question) => question.isValid)
          .toList(growable: false),
      truthTheory: TruthTheory(
        hook: theory.hook,
        whyStudentsFail: whyFail,
        corePoints: theory.corePoints,
        quickTable: theory.quickTable,
        goldenRules: theory.goldenRules,
      ),
      rapidMcqs: ConceptMcq.listFrom(json, 'rapid_mcqs')
          .where((question) => question.isValid)
          .toList(growable: false),
    );
  }

  final ConceptHeader header;
  final List<ConceptMcq> trapQuestions;
  final TruthTheory truthTheory;
  final List<ConceptMcq> rapidMcqs;

  bool get isEmpty =>
      trapQuestions.isEmpty && rapidMcqs.isEmpty && truthTheory.corePoints.isEmpty;
}

/// One subtopic as listed in the bundled index. `file` is the path inside the
/// content repository, which is also the fetch path.
class ConceptSubtopic {
  const ConceptSubtopic({
    required this.id,
    required this.slug,
    required this.titleEn,
    required this.titleHi,
    required this.topicTag,
    required this.file,
  });

  factory ConceptSubtopic.fromJson(Map<String, dynamic> json) => ConceptSubtopic(
        id: _text(json, 'id'),
        slug: _text(json, 'slug').isNotEmpty
            ? _text(json, 'slug')
            : _text(json, 'file').split('/').last.replaceAll('.json', ''),
        titleEn: _text(json, 'title_en'),
        titleHi: _text(json, 'title_hi'),
        topicTag: _text(json, 'topic_tag'),
        file: _text(json, 'file'),
      );

  final String id;
  final String slug;
  final String titleEn;
  final String titleHi;
  final String topicTag;
  final String file;

  bool get isValid => id.isNotEmpty && file.isNotEmpty && titleEn.isNotEmpty;

  String title(ConceptLanguage language) =>
      language == ConceptLanguage.hi && titleHi.isNotEmpty ? titleHi : titleEn;
}

class ConceptChapter {
  const ConceptChapter({
    required this.slug,
    required this.chapterNo,
    required this.titleEn,
    required this.titleHi,
    required this.subtopics,
  });

  final String slug;
  final int chapterNo;
  final String titleEn;
  final String titleHi;
  final List<ConceptSubtopic> subtopics;

  String title(ConceptLanguage language) =>
      language == ConceptLanguage.hi && titleHi.isNotEmpty ? titleHi : titleEn;

  int get count => subtopics.length;
}

class ConceptSubject {
  const ConceptSubject({
    required this.slug,
    required this.titleEn,
    required this.titleHi,
    required this.chapters,
  });

  final String slug;
  final String titleEn;
  final String titleHi;
  final List<ConceptChapter> chapters;

  String title(ConceptLanguage language) =>
      language == ConceptLanguage.hi && titleHi.isNotEmpty ? titleHi : titleEn;

  int get count => chapters.fold(0, (total, chapter) => total + chapter.count);
}

/// The bundled `subjects.json`: seven subjects, 63 chapters, 206 subtopics.
/// Small enough to ship in the APK so the hub works with no network at all;
/// only the opened subtopic is fetched.
class ConceptIndex {
  const ConceptIndex({
    required this.kind,
    required this.version,
    required this.subjects,
  });

  static const ConceptIndex _empty = ConceptIndex(
    kind: ConceptWidgetKind.confusionBuster,
    version: 0,
    subjects: <ConceptSubject>[],
  );

  factory ConceptIndex.fromJson(
    ConceptWidgetKind kind,
    Map<String, dynamic> json,
  ) {
    final subjects = <ConceptSubject>[];
    final raw = json['subjects'];
    if (raw is Map) {
      final entries = raw.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      for (final entry in entries) {
        final value = entry.value;
        if (value is! Map) continue;
        final subject = value.map((k, v) => MapEntry(k.toString(), v));
        final chapters = <ConceptChapter>[];
        final rawChapters = subject['chapters'];
        if (rawChapters is Map) {
          final chapterEntries = rawChapters.entries.toList();
          for (final chapterEntry in chapterEntries) {
            final body = chapterEntry.value;
            if (body is! Map) continue;
            final chapter = body.map((k, v) => MapEntry(k.toString(), v));
            final subtopics = <ConceptSubtopic>[];
            final rawSubtopics = chapter['subtopics'];
            if (rawSubtopics is Map) {
              final subtopicEntries = rawSubtopics.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key));
              for (final subtopicEntry in subtopicEntries) {
                final body2 = subtopicEntry.value;
                if (body2 is! Map) continue;
                final subtopic = ConceptSubtopic.fromJson(
                  body2.map((k, v) => MapEntry(k.toString(), v)),
                );
                if (subtopic.isValid) subtopics.add(subtopic);
              }
            }
            if (subtopics.isEmpty) continue;
            chapters.add(ConceptChapter(
              slug: chapterEntry.key.toString(),
              chapterNo: _int(chapter, 'chapter_no'),
              titleEn: _text(chapter, 'title_en'),
              titleHi: _text(chapter, 'title_hi'),
              subtopics: subtopics,
            ));
          }
        }
        chapters.sort((a, b) => a.chapterNo.compareTo(b.chapterNo));
        if (chapters.isEmpty) continue;
        subjects.add(ConceptSubject(
          slug: entry.key.toString(),
          titleEn: _text(subject, 'title_en'),
          titleHi: _text(subject, 'title_hi'),
          chapters: chapters,
        ));
      }
    }
    return ConceptIndex(
      kind: kind,
      version: _int(json, 'version'),
      subjects: subjects,
    );
  }

  factory ConceptIndex.empty(ConceptWidgetKind kind) => ConceptIndex(
        kind: kind,
        version: _empty.version,
        subjects: const <ConceptSubject>[],
      );

  final ConceptWidgetKind kind;
  final int version;
  final List<ConceptSubject> subjects;

  bool get isEmpty => subjects.isEmpty;

  int get subtopicCount =>
      subjects.fold(0, (total, subject) => total + subject.count);

  int get chapterCount => subjects.fold(
        0,
        (total, subject) => total + subject.chapters.length,
      );

  /// Every subtopic, in subject then chapter order. Used for the flat search
  /// list and for the "N of M seen" totals.
  List<ConceptSubtopic> get allSubtopics => <ConceptSubtopic>[
        for (final subject in subjects)
          for (final chapter in subject.chapters)
            ...chapter.subtopics,
      ];

  ConceptSubtopic? byId(String id) {
    for (final subject in subjects) {
      for (final chapter in subject.chapters) {
        for (final subtopic in chapter.subtopics) {
          if (subtopic.id == id) return subtopic;
        }
      }
    }
    return null;
  }

  /// Which subject and chapter a subtopic belongs to, for the topic screen's
  /// breadcrumb. Null when the id is not in this index.
  ({ConceptSubject subject, ConceptChapter chapter})? locationOf(String id) {
    for (final subject in subjects) {
      for (final chapter in subject.chapters) {
        for (final subtopic in chapter.subtopics) {
          if (subtopic.id == id) return (subject: subject, chapter: chapter);
        }
      }
    }
    return null;
  }
}

/// Day-paced unlocking for one concept widget: exactly one topic a day, in the
/// order this widget walks the index, so nobody ever faces a wall of 206 open
/// topics.
///
/// Anchored on the day the student first opened either widget — the service
/// stores that — the way RealityJourney anchors its own walk. When the pool
/// runs out the cycle simply starts again: the day counter keeps growing and
/// the unlock list stays complete.
class ConceptJourney {
  ConceptJourney({
    required this.index,
    required this.dayNumber,
    required this.step,
    required this.offset,
  });

  final ConceptIndex index;

  /// 1-based: 1 on the first day, 2 the next, and so on without an upper cap.
  final int dayNumber;

  /// The stride this widget walks the index with, so the two widgets unlock
  /// different topics on the same day.
  final int step;
  final int offset;

  late final List<ConceptSubtopic> _order = List<ConceptSubtopic>.generate(
    totalDays,
    (day) => index.allSubtopics[_mod(day * step + offset, totalDays)],
    growable: false,
  );

  /// How many days this widget's pool lasts. 206 today; if the corpus grows to
  /// a topic a day for a year, this becomes 365 and nothing else changes.
  int get totalDays => index.subtopicCount;

  /// Topics open right now. Never exceeds [totalDays].
  int get unlockedCount =>
      dayNumber >= totalDays ? totalDays : (dayNumber < 1 ? 0 : dayNumber);

  /// The topic this day's card teases and opens. Cycles once the pool ends.
  ConceptSubtopic? get todaysPick =>
      totalDays == 0 ? null : _order[_mod(dayNumber - 1, totalDays)];

  bool get isComplete => unlockedCount >= totalDays && totalDays > 0;

  double get progress =>
      totalDays == 0 ? 0 : unlockedCount / totalDays;

  /// Which pass through the pool the student is on: 1 until the pool ends.
  int get cycleNumber =>
      totalDays == 0 ? 1 : ((dayNumber - 1) ~/ totalDays) + 1;
}

int _mod(int value, int span) => ((value % span) + span) % span;
