import 'package:flutter/material.dart';

import '../models/concept_widget_models.dart';
import '../services/concept_widget_service.dart';
import '../widgets/concept_topic_scaffold.dart';
import 'confusion_buster_topic_screen.dart';
import 'trap_to_truth_topic_screen.dart';

/// The hub of one concept widget: seven subject chips, then the chapters of the
/// selected subject, then the subtopics of an opened chapter.
///
/// One class serves both widgets because the index shape is identical — only
/// the kind, the accent and the copy differ, and those come from [accentFor]
/// and [taglineFor].
///
/// Nothing here is a menu of everything. Topics unlock one a day from the
/// student's first open, so this list shows the walk so far — unlocked rows
/// open, later rows locked with the day they arrive — plus the seen-markers,
/// which are the only thing these widgets remember about reading.
class ConceptHubScreen extends StatefulWidget {
  const ConceptHubScreen({super.key, required this.kind});

  final ConceptWidgetKind kind;

  /// Confusion Buster reads as indigo, Trap to Truth as burnt orange, so the
  /// two widgets never look like one screen in two colours.
  static Color accentFor(ConceptWidgetKind kind) =>
      kind == ConceptWidgetKind.trapToTruth
          ? TrapToTruthTopicScreen.accent
          : ConfusionBusterTopicScreen.accent;

  /// Deliberately verb-led and deliberately not another "aaj ka …" card: these
  /// are study tools, not a daily drop.
  static String taglineFor(ConceptWidgetKind kind, ConceptLanguage language) {
    final isHi = language == ConceptLanguage.hi;
    if (kind == ConceptWidgetKind.trapToTruth) {
      return isHi
          ? 'पहले ट्रैप का जवाब दीजिए, फिर टॉपिक साफ़ हो जाएगा।'
          : 'Answer the trap first. The topic clears right after.';
    }
    return isHi
        ? 'दो कॉन्सेप्ट, एक तालिका — फर्क पहचानना सीखिए।'
        : 'Two concepts, one table. Learn to spot the difference.';
  }

  /// The one entry point the rest of the app uses.
  static void open(BuildContext context, ConceptWidgetKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConceptHubScreen(kind: kind),
      ),
    );
  }

  /// Pushes the topic screen that matches the widget kind.
  static void openSubtopic(
    BuildContext context,
    ConceptWidgetKind kind,
    ConceptSubtopic subtopic,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => kind == ConceptWidgetKind.trapToTruth
            ? TrapToTruthTopicScreen(subtopic: subtopic)
            : ConfusionBusterTopicScreen(subtopic: subtopic),
      ),
    );
  }

  @override
  State<ConceptHubScreen> createState() => _ConceptHubScreenState();
}

class _ConceptHubScreenState extends State<ConceptHubScreen> {
  ConceptIndex _index = ConceptIndex.empty(ConceptWidgetKind.confusionBuster);
  ConceptJourney? _journey;
  ConceptLanguage _language = ConceptLanguage.en;
  Set<String> _seen = <String>{};
  String? _subjectSlug;
  final Set<String> _expanded = <String>{};
  bool _loading = true;

  Color get _accent => ConceptHubScreen.accentFor(widget.kind);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final index = await ConceptWidgetService.loadIndex(widget.kind);
    final journey = await ConceptWidgetService.journey(widget.kind, index);
    final language = await ConceptWidgetService.language();
    final seen = await ConceptWidgetService.seenIds(widget.kind);
    if (!mounted) return;
    setState(() {
      _index = index;
      _journey = journey;
      _language = language;
      _seen = seen;
      _subjectSlug ??=
          index.subjects.isNotEmpty ? index.subjects.first.slug : null;
      _loading = false;
    });
  }

  /// Re-reads the markers after a topic screen closes, so the counters move
  /// without reloading the index.
  Future<void> _refreshSeen() async {
    final seen = await ConceptWidgetService.seenIds(widget.kind);
    if (!mounted) return;
    setState(() => _seen = seen);
  }

  Future<void> _toggleLanguage() async {
    final next = _language.other;
    setState(() => _language = next);
    await ConceptWidgetService.setLanguage(next);
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset seen progress?'),
        content: const Text(
          'The topics you opened will look unread again. No score is stored, so nothing else is lost.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ConceptWidgetService.clearSeen(widget.kind);
    await _refreshSeen();
  }

  ConceptSubject? get _subject {
    for (final subject in _index.subjects) {
      if (subject.slug == _subjectSlug) return subject;
    }
    return _index.subjects.isEmpty ? null : _index.subjects.first;
  }

  int _seenIn(List<ConceptSubtopic> subtopics) =>
      subtopics.where((item) => _seen.contains(item.id)).length;

  @override
  Widget build(BuildContext context) {
    final subject = _subject;
    final journey = _journey ??
        ConceptJourney(
          index: _index,
          dayNumber: 0,
          step: ConceptWidgetService.stepFor(widget.kind),
          offset: ConceptWidgetService.offsetFor(widget.kind),
        );
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.kind.label(_language)),
        actions: <Widget>[
          ConceptLanguageToggle(
            language: _language,
            accent: _accent,
            onTap: _toggleLanguage,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            tooltip: 'More',
            onSelected: (value) {
              if (value == 'reset') _confirmReset();
            },
            itemBuilder: (context) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'reset',
                child: Text('Reset seen progress'),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: _accent))
          : _index.isEmpty
              ? _EmptyState(
                  accent: _accent,
                  message:
                      'The topic list could not be read. This index ships inside the app, so a reinstall fixes it.',
                  onRetry: _load,
                )
              : RefreshIndicator(
                  color: _accent,
                  onRefresh: () async {
                    ConceptWidgetService.clearMemoryCache();
                    await _load();
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: <Widget>[
                      _SummaryCard(
                        accent: _accent,
                        language: _language,
                        tagline: ConceptHubScreen.taglineFor(
                          widget.kind,
                          _language,
                        ),
                        journey: journey,
                        chapters: _index.chapterCount,
                        seen: _seen.length,
                      ),
                      const SizedBox(height: 14),
                      _SubjectChips(
                        subjects: _index.subjects,
                        selected: _subjectSlug,
                        language: _language,
                        accent: _accent,
                        seenOf: (subject) => _seenIn(
                          subject.chapters
                              .expand((chapter) => chapter.subtopics)
                              .toList(),
                        ),
                        onTap: (slug) => setState(() {
                          _subjectSlug = slug;
                          _expanded.clear();
                        }),
                      ),
                      const SizedBox(height: 14),
                      if (subject == null)
                        _EmptyState(
                          accent: _accent,
                          message: 'No subjects in this index.',
                          onRetry: _load,
                        )
                      else
                        for (final chapter in subject.chapters)
                          _ChapterCard(
                            key: ValueKey<String>(
                              '${subject.slug}_${chapter.slug}',
                            ),
                            chapter: chapter,
                            language: _language,
                            accent: _accent,
                            journey: journey,
                            expanded: _expanded.contains(chapter.slug),
                            seenCount: _seenIn(chapter.subtopics),
                            seenIds: _seen,
                            onToggle: () => setState(() {
                              if (!_expanded.remove(chapter.slug)) {
                                _expanded.add(chapter.slug);
                              }
                            }),
                            onOpen: (subtopic) {
                              ConceptHubScreen.openSubtopic(
                                context,
                                widget.kind,
                                subtopic,
                              );
                              // The topic screen marks the subtopic seen on
                              // open, so a short delay lets that write land
                              // before the counters are re-read.
                              Future<void>.delayed(
                                const Duration(milliseconds: 600),
                                _refreshSeen,
                              );
                            },
                          ),
                    ],
                  ),
                ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.accent,
    required this.language,
    required this.tagline,
    required this.journey,
    required this.chapters,
    required this.seen,
  });

  final Color accent;
  final ConceptLanguage language;
  final String tagline;
  final ConceptJourney journey;
  final int chapters;
  final int seen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = journey.progress;
    final isHi = language == ConceptLanguage.hi;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.32), accent),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.30 : 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            tagline,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _Stat(
                value: '${journey.dayNumber}',
                label: isHi ? 'दिन' : 'day',
              ),
              _Stat(
                value: '${journey.unlockedCount} / ${journey.totalDays}',
                label: isHi ? 'खुले' : 'unlocked',
              ),
              _Stat(value: '$seen', label: isHi ? 'देखे' : 'seen'),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.24),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectChips extends StatelessWidget {
  const _SubjectChips({
    required this.subjects,
    required this.selected,
    required this.language,
    required this.accent,
    required this.seenOf,
    required this.onTap,
  });

  final List<ConceptSubject> subjects;
  final String? selected;
  final ConceptLanguage language;
  final Color accent;
  final int Function(ConceptSubject subject) seenOf;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: subjects.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final subject = subjects[index];
          final isOn = subject.slug == selected;
          final seen = seenOf(subject);
          return GestureDetector(
            onTap: () => onTap(subject.slug),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isOn ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isOn ? accent : accent.withValues(alpha: 0.34),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    subject.title(language),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isOn
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$seen / ${subject.count}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isOn
                          ? Colors.white.withValues(alpha: 0.86)
                          : accent.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    super.key,
    required this.chapter,
    required this.language,
    required this.accent,
    required this.journey,
    required this.expanded,
    required this.seenCount,
    required this.seenIds,
    required this.onToggle,
    required this.onOpen,
  });

  final ConceptChapter chapter;
  final ConceptLanguage language;
  final Color accent;
  final ConceptJourney journey;
  final bool expanded;
  final int seenCount;
  final Set<String> seenIds;
  final VoidCallback onToggle;
  final ValueChanged<ConceptSubtopic> onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final done = seenCount == chapter.count && chapter.count > 0;
    final unlocked =
        chapter.subtopics.where(journey.isUnlocked).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1B22) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.09)
              : const Color(0xFFE9E5F2),
        ),
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: done ? 0.22 : 0.11),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : Icons.folder_rounded,
                      size: 16,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          chapter.title(language),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          language == ConceptLanguage.hi
                              ? '$unlocked / ${chapter.count} खुले · $seenCount देखे'
                              : '$unlocked / ${chapter.count} open · $seenCount seen',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.56),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 21,
                    color: accent,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                children: <Widget>[
                  for (final subtopic in chapter.subtopics)
                    _SubtopicRow(
                      subtopic: subtopic,
                      language: language,
                      accent: accent,
                      seen: seenIds.contains(subtopic.id),
                      locked: !journey.isUnlocked(subtopic),
                      unlockDay: journey.dayOf(subtopic),
                      onTap: () => onOpen(subtopic),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SubtopicRow extends StatelessWidget {
  const _SubtopicRow({
    required this.subtopic,
    required this.language,
    required this.accent,
    required this.seen,
    required this.locked,
    required this.unlockDay,
    required this.onTap,
  });

  final ConceptSubtopic subtopic;
  final ConceptLanguage language;
  final Color accent;
  final bool seen;

  /// Days are earned, not browsed: a topic that has not reached its day shows a
  /// lock and its date instead of being tappable.
  final bool locked;
  final int unlockDay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: locked ? null : onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: locked ? 0.02 : 0.04)
              : locked
                  ? const Color(0xFFFAFAFC)
                  : const Color(0xFFF8F6FD),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              locked
                  ? Icons.lock_rounded
                  : seen
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
              size: 16,
              color: locked
                  ? onSurface.withValues(alpha: 0.22)
                  : seen
                      ? const Color(0xFF16A34A)
                      : onSurface.withValues(alpha: 0.28),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                subtopic.title(language),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.2,
                  height: 1.32,
                  fontWeight: FontWeight.w600,
                  color: locked
                      ? onSurface.withValues(alpha: 0.42)
                      : onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              locked ? 'Din $unlockDay' : '5 min',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: accent.withValues(alpha: 0.85),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.accent,
    required this.message,
    required this.onRetry,
  });

  final Color accent;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.inbox_rounded, size: 40, color: accent.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
