import 'package:flutter/material.dart';

import '../models/concept_widget_models.dart';
import '../screens/confusion_buster_topic_screen.dart';
import '../screens/trap_to_truth_topic_screen.dart';
import '../services/concept_widget_service.dart';

/// The two fast-track concept cards on the home tab.
///
/// They are siblings, not one card in two colours, and they do not even tease
/// the same way. [TrapToTruthTeaserCard] puts an actual trap question on the
/// card: the student answers it right there on the home feed, usually gets it
/// wrong, and the payoff line tells them which statement was wearing the wrong
/// label — the curiosity is spent outside the widget, so opening it is about
/// the topic and not about finding out what happened.
/// [ConfusionBusterTeaserCard] keeps the quieter mechanic: one hidden line that
/// states the difference between two confusable names.
///
/// Each card teases one topic a day, picked from the bundled index, so the card
/// itself paints on a first launch with no network. Only the middle block needs
/// the fetched file, and a failed fetch leaves the title, the counters and both
/// buttons working.
///
/// Neither card scores anything, and neither hands out the whole library: the
/// day counter and the bar come from the journey — one topic unlocks per day,
/// from the student's first open — so the card teases today's topic only. An
/// answer tapped on the card is forgotten the moment it scrolls away.
/// Confusion Buster reads as violet, Trap to Truth as teal; the topic
/// screens own those colours, so the cards ask them rather than keeping a copy.
Color _accentFor(ConceptWidgetKind kind) =>
    kind == ConceptWidgetKind.trapToTruth
        ? TrapToTruthTopicScreen.accent
        : ConfusionBusterTopicScreen.accent;

/// The only door into either widget now: today's topic, straight from the card.
void _openTopic(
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

class TrapToTruthTeaserCard extends StatefulWidget {
  const TrapToTruthTeaserCard({super.key, required this.isDarkMode});

  final bool isDarkMode;

  @override
  State<TrapToTruthTeaserCard> createState() => _TrapToTruthTeaserCardState();
}

class _TrapToTruthTeaserCardState extends State<TrapToTruthTeaserCard> {
  _TeaserData? _data;
  ConceptJourney? _journey;
  int _streak = 0;
  TrapToTruth? _payload;
  bool _loading = true;
  bool _fetchFailed = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final kind = ConceptWidgetKind.trapToTruth;
    final data = await _loadTeaserData(kind);
    final journey = await ConceptWidgetService.journey(kind, data.index);
    final streak = await ConceptWidgetService.streakDays();
    if (!mounted) return;
    setState(() {
      _data = data;
      _journey = journey;
      _streak = streak;
      _loading = false;
    });

    final pick = journey.todaysPick;
    if (pick == null) return;
    final payload = await ConceptWidgetService.fetchTrapToTruth(pick);
    if (!mounted) return;
    setState(() {
      _payload = payload;
      _fetchFailed = payload == null;
    });
  }

  Future<void> _retryFetch(ConceptSubtopic pick) async {
    setState(() => _fetchFailed = false);
    final payload = await ConceptWidgetService.fetchTrapToTruth(pick);
    if (!mounted) return;
    setState(() {
      _payload = payload;
      _fetchFailed = payload == null;
    });
  }

  Future<void> _refreshSeen() async {
    final kind = ConceptWidgetKind.trapToTruth;
    final seen = await ConceptWidgetService.seenIds(kind);
    final mastered = await ConceptWidgetService.masteredIds(kind);
    final streak = await ConceptWidgetService.streakDays();
    if (!mounted) return;
    final current = _data;
    if (current == null) return;
    setState(() {
      _data = _TeaserData(
        index: current.index,
        language: current.language,
        seen: seen,
        mastered: mastered,
      );
      _streak = streak;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final journey = _journey;
    if (_loading || data == null || journey == null) {
      return const SizedBox.shrink();
    }
    final pick = journey.todaysPick;
    if (pick == null) return const SizedBox.shrink();

    final payload = _payload;
    final questions = payload?.trapQuestions ?? const <ConceptMcq>[];
    final theory = payload?.truthTheory;

    Widget middle;
    if (questions.isNotEmpty) {
      middle = _TrapQuestionBlock(
        question: questions.first,
        remaining: questions.length - 1,
        language: data.language,
        truthLine: theory == null ? null : _firstSentence(theory.hook),
      );
    } else if (_fetchFailed) {
      middle = _OfflineBlock(
        text: 'Trap sawaal download nahi hua. Topic kholiye — wahan retry milega.',
        onRetry: () => _retryFetch(pick),
      );
    } else {
      middle = const _WaitingBlock(lines: 4);
    }

    return _TeaserChrome(
      accent: _accentFor(ConceptWidgetKind.trapToTruth),
      isDarkMode: widget.isDarkMode,
      icon: '🪤',
      widgetName: 'Trap to Truth',
      widgetBlurb: data.language == ConceptLanguage.hi
          ? 'परीक्षा के ट्रैप: पहले वही गलतफ़हमी, फिर उसका सच'
          : 'Exam ke traps: pehle wahi galat fehmi, phir uska sach',
      topicLabel: '',
      chip: _subjectOf(data.index, pick),
      title: '',
      structureLine: '',
      showJourneyRow: false,
      middle: middle,
      journey: journey,
      rightLabel: _rightLabel(data, pick),
      streakDays: _streak,
      primaryLabel: 'Topic clear karein',
      onPrimary: () async {
        _openTopic(context, ConceptWidgetKind.trapToTruth, pick);
        await _refreshSeen();
      },
    );
  }
}

/// See [TrapToTruthTeaserCard] for how the pair behaves.
class ConfusionBusterTeaserCard extends StatefulWidget {
  const ConfusionBusterTeaserCard({super.key, required this.isDarkMode});

  final bool isDarkMode;

  @override
  State<ConfusionBusterTeaserCard> createState() =>
      _ConfusionBusterTeaserCardState();
}

class _ConfusionBusterTeaserCardState extends State<ConfusionBusterTeaserCard> {
  _TeaserData? _data;
  ConceptJourney? _journey;
  int _streak = 0;
  bool _loading = true;

  bool _revealed = false;
  bool _fetching = false;
  bool _fetchFailed = false;
  String? _revealLine;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final kind = ConceptWidgetKind.confusionBuster;
    final data = await _loadTeaserData(kind);
    final journey = await ConceptWidgetService.journey(kind, data.index);
    final streak = await ConceptWidgetService.streakDays();
    if (!mounted) return;
    setState(() {
      _data = data;
      _journey = journey;
      _streak = streak;
      _loading = false;
    });
  }

  Future<void> _reveal(ConceptSubtopic pick) async {
    if (_revealed || _fetching) return;
    setState(() => _fetching = true);
    final data = await ConceptWidgetService.fetchConfusionBuster(pick);
    final line = data == null ? null : _firstSentence(data.quickAnchor);
    if (!mounted) return;
    setState(() {
      _fetching = false;
      _revealed = true;
      _revealLine = line;
      _fetchFailed = line == null || line.isEmpty;
    });
  }

  Future<void> _refreshSeen() async {
    final kind = ConceptWidgetKind.confusionBuster;
    final seen = await ConceptWidgetService.seenIds(kind);
    final mastered = await ConceptWidgetService.masteredIds(kind);
    final streak = await ConceptWidgetService.streakDays();
    if (!mounted) return;
    final current = _data;
    if (current == null) return;
    setState(() {
      _data = _TeaserData(
        index: current.index,
        language: current.language,
        seen: seen,
        mastered: mastered,
      );
      _streak = streak;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final journey = _journey;
    if (_loading || data == null || journey == null) {
      return const SizedBox.shrink();
    }
    final pick = journey.todaysPick;
    if (pick == null) return const SizedBox.shrink();

    return _TeaserChrome(
      accent: _accentFor(ConceptWidgetKind.confusionBuster),
      isDarkMode: widget.isDarkMode,
      icon: '⚖️',
      widgetName: 'Confusion Buster',
      widgetBlurb: '',
      topicLabel:
          data.language == ConceptLanguage.hi ? 'आज का टॉपिक' : 'AAJ KA TOPIC',
      chip: _subjectOf(data.index, pick),
      title: pick.title(data.language),
      structureLine: 'X vs Y  •  table  •  exceptions  •  10 drill  •  5 min',
      showJourneyRow: true,
      middle: _revealed
          ? _LineBlock(
              tag: _fetchFailed ? 'ABHI NAHI MILA' : 'EK LINE MEIN FARAK',
              body: _fetchFailed
                  ? 'Line download nahi hui. Topic kholiye — wahan retry milega.'
                  : _revealLine!,
            )
          : _HiddenLineBlock(
              tag: 'DO NAAM, EK FARK',
              hint: 'Do concepts jo exam mein ek jaise lagte hain. Ek line mein '
                  'fark chhupa hai.',
              action: _fetching ? 'La rahe hain…' : 'Farak dekhein',
              busy: _fetching,
              onTap: () => _reveal(pick),
            ),
      journey: journey,
      rightLabel: _rightLabel(data, pick),
      streakDays: _streak,
      primaryLabel: 'Farak padhein',
      onPrimary: () async {
        _openTopic(context, ConceptWidgetKind.confusionBuster, pick);
        await _refreshSeen();
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════
// shared
// ══════════════════════════════════════════════════════════════

class _TeaserData {
  const _TeaserData({
    required this.index,
    required this.language,
    required this.seen,
    required this.mastered,
  });

  final ConceptIndex index;
  final ConceptLanguage language;
  final Set<String> seen;
  final Set<String> mastered;
}

Future<_TeaserData> _loadTeaserData(ConceptWidgetKind kind) async {
  final index = await ConceptWidgetService.loadIndex(kind);
  final language = await ConceptWidgetService.language();
  final seen = await ConceptWidgetService.seenIds(kind);
  final mastered = await ConceptWidgetService.masteredIds(kind);
  return _TeaserData(
    index: index,
    language: language,
    seen: seen,
    mastered: mastered,
  );
}

/// What the card's right-hand slot says about today's topic: finished beats
/// opened beats untouched.
String _rightLabel(_TeaserData data, ConceptSubtopic pick) {
  if (data.mastered.contains(pick.id)) return 'Mastered ✓✓';
  if (data.seen.contains(pick.id)) return 'Yeh padh chuke ✓';
  return '${data.seen.length} dekhe';
}

String _subjectOf(ConceptIndex index, ConceptSubtopic pick) {
  final location = index.locationOf(pick.id);
  final title = location?.subject.title(ConceptLanguage.en) ?? '';
  return title.toUpperCase();
}

final RegExp _wrongWord =
    RegExp(r'\b(wrong|incorrect|false)\b', caseSensitive: false);

/// Splits on a sentence end that is followed by a space, so "R.H. Whittaker"
/// and "(…pouch rakhta hai!)" survive as one piece.
List<String> _sentences(String text) {
  final out = <String>[];
  final buffer = StringBuffer();
  for (int i = 0; i < text.length; i++) {
    final char = text[i];
    buffer.write(char);
    final ends = char == '.' || char == '।' || char == '!' || char == '?';
    final followedBySpace =
        i + 1 < text.length && (text[i + 1] == ' ' || text[i + 1] == '\n');
    final isLast = i == text.length - 1;
    if (ends && (followedBySpace || isLast)) {
      final piece = buffer.toString().trim();
      if (piece.isNotEmpty) out.add(piece);
      buffer.clear();
    }
  }
  final tail = buffer.toString().trim();
  if (tail.isNotEmpty) out.add(tail);
  return out;
}

String _cap(String text, int limit) => text.length > limit
    ? '${text.substring(0, limit - 1).trim()}…'
    : text;

/// The generated statement traps open with "Consider the following statements
/// about <topic>:", and the Hindi twin ends with "…पर विचार कीजिए:". The card
/// title already names the topic, so that one line goes — but only on an exact
/// match, which leaves the 280 hand-written single-line traps untouched.
String _stripPreamble(String stem) {
  final cut = stem.indexOf('\n');
  if (cut <= 0) return stem;
  final first = stem.substring(0, cut).trim();
  if (!first.endsWith(':')) return stem;
  final matches =
      first.startsWith('Consider the following statements about ') ||
          first.endsWith('निम्नलिखित कथनों पर विचार कीजिए:');
  return matches ? stem.substring(cut + 1).trim() : stem;
}

/// The one line the Confusion Buster card hides: the first sentence of the
/// anchor.
String? _firstSentence(String text) {
  final parts = _sentences(text.trim());
  if (parts.isEmpty) return null;
  return _cap(parts.first, 210);
}

/// The line that actually pays off after a trap is answered.
///
/// A generated trap explanation runs "Statement 1 correctly defines X.
/// Statement 2 is wrong: that line defines Y. X is defined as: …" — the first
/// sentence is the least interesting of the three, so the one that names the
/// mistake wins. Hand-written explanations are usually a single punchy
/// sentence, which is returned whole.
String _payoffLine(String text) {
  final parts = _sentences(text.trim());
  if (parts.isEmpty) return '';
  if (parts.length == 1) return _cap(parts.first, 230);
  for (final part in parts) {
    if (_wrongWord.hasMatch(part)) return _cap(part, 230);
  }
  return _cap(parts.take(2).join(' '), 230);
}

/// The card shell both teasers share: gradient, a Know-Your-Bihar style
/// heading (icon tile + the widget's own name + one line saying what the
/// widget IS, so the first glance answers "ye kis bare me hai"), then today's
/// topic under an AAJ KA TOPIC label, the structure line, whatever the widget
/// puts in the middle, the seen counter and the primary button.
class _TeaserChrome extends StatelessWidget {
  const _TeaserChrome({
    required this.accent,
    required this.isDarkMode,
    required this.icon,
    required this.widgetName,
    required this.widgetBlurb,
    required this.topicLabel,
    required this.chip,
    required this.title,
    required this.structureLine,
    required this.middle,
    required this.journey,
    required this.rightLabel,
    required this.streakDays,
    required this.showJourneyRow,
    required this.primaryLabel,
    required this.onPrimary,
  });

  final Color accent;
  final bool isDarkMode;
  final String icon;
  final String widgetName;
  final String widgetBlurb;
  final String topicLabel;
  final String chip;
  final String title;
  final String structureLine;
  final Widget middle;
  final ConceptJourney journey;
  final String rightLabel;
  final int streakDays;

  /// The DIN n / 206 + streak + seen/mastered row. Trap to Truth hides it:
  /// that card wants the question to be the whole card, not a dashboard.
  final bool showJourneyRow;
  final String primaryLabel;
  final Future<void> Function() onPrimary;

  @override
  Widget build(BuildContext context) {
    final deep = Color.alphaBlend(Colors.black.withValues(alpha: 0.42), accent);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[accent, deep],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: deep.withValues(alpha: isDarkMode ? 0.42 : 0.26),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        icon,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widgetName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            color: Colors.white,
                          ),
                        ),
                        if (widgetBlurb.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                          widgetBlurb,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (chip.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        chip,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 11),
              if (title.isNotEmpty) ...<Widget>[
              Text(
                topicLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  height: 1.28,
                  letterSpacing: -0.3,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              ],
              if (structureLine.isNotEmpty) ...<Widget>[
                Text(
                  structureLine,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: Colors.white.withValues(alpha: 0.84),
                  ),
                ),
                const SizedBox(height: 9),
              ],
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: middle,
              ),
              if (showJourneyRow) _progressRow(journey, rightLabel, streakDays),
              const SizedBox(height: 11),
              SizedBox(
                width: double.infinity,
                child: _primaryButton(primaryLabel, onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The journey read-out: which day of the walk the student is on, how many
/// topics that has unlocked, and how far through the pool that is.
Widget _progressRow(
  ConceptJourney journey,
  String rightLabel,
  int streakDays,
) {
  final total = journey.totalDays;
  final dayLabel = journey.isComplete
      ? 'DIN ${journey.dayNumber} · cycle ${journey.cycleNumber}'
      : 'DIN ${journey.dayNumber} / $total';
  final leftLabel =
      streakDays > 0 ? '$dayLabel  ·  🔥 $streakDays din' : dayLabel;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              leftLabel,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
                color: Colors.white.withValues(alpha: 0.95),
              ),
            ),
            const Spacer(),
            Text(
              rightLabel,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: journey.progress,
            minHeight: 4,
            backgroundColor: Colors.white.withValues(alpha: 0.22),
            valueColor: AlwaysStoppedAnimation<Color>(
              Colors.white.withValues(alpha: 0.95),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _primaryButton(String label, Future<void> Function() onTap) {
  return Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const SizedBox(width: 5),
            const Text(
              '→',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A tag plus one line, on the card's own translucent panel.
class _LineBlock extends StatelessWidget {
  const _LineBlock({required this.tag, required this.body});

  final String tag;
  final String body;

  @override
  Widget build(BuildContext context) {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _tag(tag),
          const SizedBox(height: 4),
          Text(
            body,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.98),
            ),
          ),
        ],
      ),
    );
  }
}

class _HiddenLineBlock extends StatelessWidget {
  const _HiddenLineBlock({
    required this.tag,
    required this.hint,
    required this.action,
    required this.busy,
    required this.onTap,
  });

  final String tag;
  final String hint;
  final String action;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _tag(tag),
          const SizedBox(height: 4),
          Text(
            hint,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.42,
              color: Colors.white.withValues(alpha: 0.97),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: busy ? null : onTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (busy)
                  const SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  const Icon(Icons.visibility_rounded,
                      size: 13, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  action,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                    color: Colors.white.withValues(alpha: 0.95),
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown while today's file is on its way. Fixed height so the card does not
/// jump twice.
class _WaitingBlock extends StatelessWidget {
  const _WaitingBlock({required this.lines});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 7),
              _tag('TRAP LAAYA JA RAHA HAI'),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < lines; i++)
            Container(
              height: 8,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: i == lines - 1 ? 0.14 : 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              width: i == lines - 1 ? 140 : double.infinity,
            ),
        ],
      ),
    );
  }
}

class _OfflineBlock extends StatelessWidget {
  const _OfflineBlock({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _tag('ABHI NAHI MILA'),
          const SizedBox(height: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onRetry,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.refresh_rounded, size: 13, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'Phir koshish karein',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.95),
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's trap question, answerable right on the home card.
///
/// Generated traps arrive as "Consider the following statements… 1. … 2. …"
/// where one statement is a real definition wearing the wrong label; the
/// hand-written ones are a single question with four concept names. One
/// renderer covers both because it simply prints the stem, keeps its line
/// breaks and lays the four options underneath.
class _TrapQuestionBlock extends StatefulWidget {
  const _TrapQuestionBlock({
    required this.question,
    required this.remaining,
    required this.language,
    required this.truthLine,
  });

  final ConceptMcq question;

  /// How many further traps wait inside the topic, for the nudge line.
  final int remaining;

  final ConceptLanguage language;

  /// One line of the topic itself, shown only after a wrong tap: the student
  /// who got it right needs no extra pull, and the card stays short.
  final String? truthLine;

  @override
  State<_TrapQuestionBlock> createState() => _TrapQuestionBlockState();
}

class _TrapQuestionBlockState extends State<_TrapQuestionBlock> {
  int? _picked;

  bool get _answered => _picked != null;

  bool get _isRight => _picked == widget.question.answer;

  @override
  void didUpdateWidget(covariant _TrapQuestionBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.pId != widget.question.pId) {
      setState(() => _picked = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stem = _stripPreamble(widget.question.question(widget.language));
    final options = widget.question.options(widget.language);
    final statementTrap = stem.contains('\n');

    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.bolt_rounded, size: 13, color: Colors.white),
              const SizedBox(width: 5),
              _tag(statementTrap
                  ? 'TRAP · EK STATEMENT GALAT LABEL KE SAATH'
                  : 'TRAP SAWAAL'),
              const Spacer(),
              if (!_answered)
                _tag('TAP KARKE JAWAB DO'),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            stem,
            style: TextStyle(
              fontSize: 13.4,
              fontWeight: FontWeight.w800,
              height: 1.45,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 9),
          for (int i = 0; i < options.length; i++) ...<Widget>[
            _option(i, options[i]),
            if (i != options.length - 1) const SizedBox(height: 6),
          ],
          if (_answered) ...<Widget>[
            const SizedBox(height: 9),
            _verdict(),
          ],
        ],
      ),
    );
  }

  Widget _option(int index, String label) {
    final isAnswer = index == widget.question.answer;
    final isPicked = index == _picked;

    Color background = Colors.white.withValues(alpha: 0.14);
    Color text = Colors.white.withValues(alpha: 0.97);
    IconData? mark;

    if (_answered) {
      if (isAnswer) {
        background = Colors.white;
        text = const Color(0xFF115E59);
        mark = Icons.check_circle_rounded;
      } else if (isPicked) {
        background = Colors.white.withValues(alpha: 0.32);
        mark = Icons.cancel_rounded;
      } else {
        background = Colors.white.withValues(alpha: 0.08);
        text = Colors.white.withValues(alpha: 0.55);
      }
    }

    return GestureDetector(
      onTap: _answered ? null : () => setState(() => _picked = index),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: Colors.white.withValues(alpha: _answered && !isAnswer && !isPicked ? 0.10 : 0.28),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              String.fromCharCode(65 + index),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: text.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  fontWeight: isAnswer && _answered ? FontWeight.w900 : FontWeight.w700,
                  color: text,
                ),
              ),
            ),
            if (mark != null) ...<Widget>[
              const SizedBox(width: 6),
              Icon(
                mark,
                size: 14,
                color: isAnswer ? const Color(0xFF15803D) : Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _verdict() {
    final explanation = _payoffLine(widget.question.explanation);
    final truth = widget.truthLine ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                _isRight ? Icons.verified_rounded : Icons.lightbulb_rounded,
                size: 13,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              _tag(_isRight ? 'PAKAD LIYA' : 'YAHAN PHASNA HAI'),
            ],
          ),
          if (explanation.isNotEmpty) ...<Widget>[
            const SizedBox(height: 5),
            Text(
              explanation,
              style: TextStyle(
                fontSize: 11.3,
                fontWeight: FontWeight.w700,
                height: 1.46,
                color: Colors.white.withValues(alpha: 0.98),
              ),
            ),
          ],
          if (truth.isNotEmpty && !_isRight) ...<Widget>[
            const SizedBox(height: 7),
            Text(
              truth,
              style: TextStyle(
                fontSize: 10.8,
                fontWeight: FontWeight.w600,
                height: 1.44,
                fontStyle: FontStyle.italic,
                color: Colors.white.withValues(alpha: 0.88),
              ),
            ),
          ],
          if (widget.remaining > 0) ...<Widget>[
            const SizedBox(height: 7),
            Text(
              'Doosra trap topic ke andar hai →',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _tag(String text) {
  return Text(
    text,
    style: TextStyle(
      fontSize: 8.5,
      fontWeight: FontWeight.w900,
      letterSpacing: 0.7,
      color: Colors.white.withValues(alpha: 0.85),
    ),
  );
}

Widget _panel({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(13),
    ),
    child: child,
  );
}
