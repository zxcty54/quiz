import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../models/concept_widget_models.dart';
import '../services/concept_widget_service.dart';
import '../widgets/concept_mcq_card.dart';
import '../widgets/concept_topic_scaffold.dart';

/// One Trap to Truth subtopic: walk into the trap first, then get the topic.
///
/// The sequence is the point. Two trap questions sit at the top and are usually
/// wrong-answer magnets — the second statement of each is a real definition
/// wearing the wrong label. Only then does the theory open: the hook, why
/// students fall for it, the titled core points, a three-column quick table and
/// two golden rules. Eight rapid-fire recall questions follow, with a live
/// tally that exists only on screen.
///
/// The theory is behind one tap rather than always open, so a student who has
/// not attempted the traps cannot skip straight past them. It is a tap, not a
/// lock — nothing is graded here.
class TrapToTruthTopicScreen extends StatefulWidget {
  const TrapToTruthTopicScreen({super.key, required this.subtopic});

  final ConceptSubtopic subtopic;

  /// Burnt orange, against the Confusion Buster's indigo.
  static const Color accent = Color(0xFF0D9488);

  /// The "students get this wrong" block uses a different colour so it does not
  /// read as part of the same card.
  static const Color warning = Color(0xFFB91C1C);

  @override
  State<TrapToTruthTopicScreen> createState() => _TrapToTruthTopicScreenState();
}

class _TrapToTruthTopicScreenState extends State<TrapToTruthTopicScreen> {
  bool _theoryOpen = false;
  int _trapsAnswered = 0;
  int _trapsCorrect = 0;
  int _rapidAnswered = 0;
  int _rapidCorrect = 0;

  /// Bumping this rebuilds every question from scratch: the replay button's
  /// whole job. Reveals and tallies reset; the theory stays open, earned.
  int _attempt = 0;
  String _masterNote = '';
  int _streak = 0;

  void _registerTrap(bool wasCorrect, TrapToTruth data) {
    final finishes = _trapsAnswered + 1 >= data.trapQuestions.length &&
        _rapidAnswered >= data.rapidMcqs.length &&
        data.rapidMcqs.isNotEmpty;
    setState(() {
      _trapsAnswered += 1;
      if (wasCorrect) _trapsCorrect += 1;
    });
    if (wasCorrect) HapticFeedback.lightImpact();
    // Traps sit above the rapid list, but nothing stops a student from doing
    // the rapid fire first; the finish line must fire from whichever side is
    // answered last.
    if (finishes) _celebrate();
  }

  void _registerRapid(bool wasCorrect, TrapToTruth data) {
    final finishes = _rapidAnswered + 1 >= data.rapidMcqs.length &&
        _trapsAnswered >= data.trapQuestions.length;
    setState(() {
      _rapidAnswered += 1;
      if (wasCorrect) _rapidCorrect += 1;
    });
    if (wasCorrect) HapticFeedback.lightImpact();
    if (finishes) _celebrate();
  }

  Future<void> _celebrate() async {
    HapticFeedback.mediumImpact();
    final fresh = await ConceptWidgetService.markMastered(
      ConceptWidgetKind.trapToTruth,
      widget.subtopic.id,
    );
    final streak = await ConceptWidgetService.registerStreakDay();
    if (!mounted) return;
    setState(() {
      _masterNote = fresh
          ? 'Mastered list me jud gaya ✓'
          : 'Pehle se mastered tha — phir bhi shaaba';
      _streak = streak;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConceptTopicScaffold<TrapToTruth>(
      kind: ConceptWidgetKind.trapToTruth,
      accent: TrapToTruthTopicScreen.accent,
      subtopic: widget.subtopic,
      loader: () => ConceptWidgetService.fetchTrapToTruth(widget.subtopic),
      builder: _body,
    );
  }

  Widget _body(BuildContext context, TrapToTruth data, ConceptLanguage language) {
    const accent = TrapToTruthTopicScreen.accent;
    const warning = TrapToTruthTopicScreen.warning;
    final header = data.header;
    final isHi = language == ConceptLanguage.hi;
    final theory = data.truthTheory;
    final allTrapsDone = _trapsAnswered >= data.trapQuestions.length &&
        data.trapQuestions.isNotEmpty;

    return ListView(
      key: ValueKey<int>(_attempt),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 34),
      children: <Widget>[
        Text(
          header.title(language).isNotEmpty
              ? header.title(language)
              : widget.subtopic.title(language),
          style: const TextStyle(
            fontSize: 20,
            height: 1.28,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            if (header.chapterTitle(language).isNotEmpty)
              ConceptPill(
                label: header.chapterTitle(language),
                accent: accent,
                icon: Icons.folder_rounded,
              ),
            for (final tag in header.examTags.take(3))
              ConceptPill(label: tag, accent: accent),
            ConceptPill(
              label: '${header.estimatedMinutes} min',
              accent: accent,
              icon: Icons.schedule_rounded,
            ),
          ],
        ),

        // 1. The traps.
        if (data.trapQuestions.isNotEmpty) ...<Widget>[
          ConceptSectionTitle(
            title: isHi ? 'पहले ट्रैप' : 'First, the traps',
            accent: warning,
            icon: Icons.bolt_rounded,
            trailing: Text(
              '${data.trapQuestions.length} questions',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: warning.withValues(alpha: 0.8),
              ),
            ),
          ),
          Text(
            isHi
                ? 'हर कथन में एक परिभाषा गलत लेबल के साथ है। पकड़िए।'
                : 'One statement in each question wears the wrong label. Catch it.',
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < data.trapQuestions.length; i++)
            ConceptMcqCard(
              question: data.trapQuestions[i],
              language: language,
              accent: warning,
              position: isHi ? 'ट्रैप ${i + 1}' : 'TRAP ${i + 1}',
              onAnswered: (wasCorrect) => _registerTrap(wasCorrect, data),
            ),
        ],

        // 2. The gate into the theory.
        if (!_theoryOpen)
          _RevealButton(
            accent: accent,
            ready: allTrapsDone,
            title: isHi ? 'अब सच देखिए' : 'Now see the truth',
            subtitle: allTrapsDone
                ? (isHi
                    ? 'ट्रैप पूरे — असली टॉपिक खुलने को तैयार'
                    : 'Traps done — the real topic is ready')
                : (isHi
                    ? 'पहले ट्रैप की कोशिश कीजिए, या सीधे खोलिए'
                    : 'Attempt the traps first, or open it straight away'),
            onTap: () => setState(() => _theoryOpen = true),
          ),

        // 3. The theory.
        if (_theoryOpen) ...<Widget>[
          ConceptSectionTitle(
            title: isHi ? 'असली टॉपिक' : 'The topic, cleared',
            accent: accent,
            icon: Icons.menu_book_rounded,
          ),
          if (theory.hook.isNotEmpty)
            ConceptCard(
              borderColor: accent.withValues(alpha: 0.28),
              child: Text(
                theory.hook,
                style: const TextStyle(fontSize: 13.8, height: 1.55, fontWeight: FontWeight.w600),
              ),
            ),
          if (theory.whyStudentsFail.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            _WhyFail(text: theory.whyStudentsFail, accent: warning),
          ],
          if (theory.corePoints.isNotEmpty) ...<Widget>[
            ConceptSectionTitle(
              title: isHi ? 'मुख्य बिंदु' : 'Core points',
              accent: accent,
              icon: Icons.lightbulb_rounded,
            ),
            for (int i = 0; i < theory.corePoints.length; i++)
              _CorePointCard(
                index: i + 1,
                point: theory.corePoints[i],
                accent: accent,
              ),
          ],
          if (theory.quickTable.isValid) ...<Widget>[
            ConceptSectionTitle(
              title: isHi ? 'क्विक टेबल' : 'Quick table',
              accent: accent,
              icon: Icons.table_chart_rounded,
            ),
            _QuickTableCard(table: theory.quickTable, accent: accent),
          ],
          if (theory.goldenRules.isNotEmpty) ...<Widget>[
            ConceptSectionTitle(
              title: isHi ? 'गोल्डन रूल्स' : 'Golden rules',
              accent: accent,
              icon: Icons.workspace_premium_rounded,
            ),
            for (final rule in theory.goldenRules) _GoldenRule(text: rule, accent: accent),
          ],

          // 4. Rapid fire.
          if (data.rapidMcqs.isNotEmpty) ...<Widget>[
            ConceptSectionTitle(
              title: isHi ? 'रैपिड फायर' : 'Rapid fire',
              accent: accent,
              icon: Icons.speed_rounded,
              trailing: _RapidTally(
                answered: _rapidAnswered,
                total: data.rapidMcqs.length,
                correct: _rapidCorrect,
                accent: accent,
              ),
            ),
            for (int i = 0; i < data.rapidMcqs.length; i++)
              ConceptMcqCard(
                question: data.rapidMcqs[i],
                language: language,
                accent: accent,
                compact: true,
                position: '${i + 1} / ${data.rapidMcqs.length}',
                onAnswered: (wasCorrect) => _registerRapid(wasCorrect, data),
              ),
            if (_rapidAnswered >= data.rapidMcqs.length)
              _DoneBanner(
                correct: _rapidCorrect,
                total: data.rapidMcqs.length,
                accent: accent,
                language: language,
              ),
            if (data.rapidMcqs.isNotEmpty &&
                _trapsAnswered >= data.trapQuestions.length &&
                _rapidAnswered >= data.rapidMcqs.length)
              ConceptMasteryCard(
                language: language,
                accent: accent,
                correct: _trapsCorrect + _rapidCorrect,
                total: data.trapQuestions.length + data.rapidMcqs.length,
                recap: firstSentence(theory.goldenRules.isNotEmpty
                    ? theory.goldenRules.first
                    : theory.hook),
                note: _masterNote,
                streakDays: _streak,
                nextLine: isHi
                    ? 'अगला टॉपिक कल खुलेगा — कार्ड पर मिलेगा।'
                    : 'The next topic unlocks tomorrow — it will be on your card.',
                onReplay: () => setState(() {
                  _attempt += 1;
                  _trapsAnswered = 0;
                  _trapsCorrect = 0;
                  _rapidAnswered = 0;
                  _rapidCorrect = 0;
                  _masterNote = '';
                }),
              ),
          ],
        ],

        const SizedBox(height: 8),
        Center(
          child: Text(
            isHi
                ? 'यह टॉपिक आपके डिवाइस पर 7 दिन तक रहता है'
                : 'Saved on this device for 7 days · no score is stored',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ),
      ],
    );
  }
}

class _RevealButton extends StatelessWidget {
  const _RevealButton({
    required this.accent,
    required this.ready,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color accent;
  final bool ready;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: accent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    ready ? Icons.verified_rounded : Icons.lock_open_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_downward_rounded, size: 18, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WhyFail extends StatelessWidget {
  const _WhyFail({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.17 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.psychology_alt_rounded, size: 15, color: accent),
              const SizedBox(width: 6),
              Text(
                'WHY STUDENTS FALL FOR IT',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _CorePointCard extends StatelessWidget {
  const _CorePointCard({
    required this.index,
    required this.point,
    required this.accent,
  });

  final int index;
  final CorePoint point;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ConceptCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$index',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (point.heading.isNotEmpty)
                  Text(
                    point.heading,
                    style: const TextStyle(
                      fontSize: 13.8,
                      height: 1.34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (point.heading.isNotEmpty && point.body.isNotEmpty)
                  const SizedBox(height: 5),
                if (point.body.isNotEmpty)
                  Text(
                    point.body,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.52,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.86),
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

class _QuickTableCard extends StatelessWidget {
  const _QuickTableCard({required this.table, required this.accent});

  final QuickTable table;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE6E2F0);
    final columns = table.headers.length;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
        color: isDark ? const Color(0xFF1B1B22) : Colors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          Container(
            color: accent.withValues(alpha: isDark ? 0.26 : 0.09),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: <Widget>[
                for (int c = 0; c < columns; c++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: c == columns - 1 ? 0 : 7),
                      child: Text(
                        table.headers[c],
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (int r = 0; r < table.rows.length; r++) ...<Widget>[
            if (r > 0) Divider(height: 1, thickness: 1, color: border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int c = 0; c < columns; c++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: c == columns - 1 ? 0 : 7),
                        child: Text(
                          c < table.rows[r].length ? table.rows[r][c] : '',
                          style: TextStyle(
                            fontSize: 11.6,
                            height: 1.38,
                            fontWeight: c == 0 ? FontWeight.w800 : FontWeight.w500,
                            color: c == 0
                                ? accent
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoldenRule extends StatelessWidget {
  const _GoldenRule({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            accent.withValues(alpha: isDark ? 0.20 : 0.09),
            accent.withValues(alpha: isDark ? 0.10 : 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: accent.withValues(alpha: 0.26)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.star_rounded, size: 16, color: accent),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.48,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RapidTally extends StatelessWidget {
  const _RapidTally({
    required this.answered,
    required this.total,
    required this.correct,
    required this.accent,
  });

  final int answered;
  final int total;
  final int correct;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        answered == 0 ? '$total questions' : '$correct / $answered right',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent),
      ),
    );
  }
}

class _DoneBanner extends StatelessWidget {
  const _DoneBanner({
    required this.correct,
    required this.total,
    required this.accent,
    required this.language,
  });

  final int correct;
  final int total;
  final Color accent;
  final ConceptLanguage language;

  @override
  Widget build(BuildContext context) {
    final isHi = language == ConceptLanguage.hi;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.emoji_events_rounded, size: 22, color: accent),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$correct / $total ${isHi ? 'सही' : 'right'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isHi
                      ? 'यह गिनती सिर्फ यहीं रहती है — कोई स्कोर सेव नहीं होता।'
                      : 'This tally stays on screen only — no score is saved.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.62),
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
