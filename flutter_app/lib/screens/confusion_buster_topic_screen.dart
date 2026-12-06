import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../models/concept_widget_models.dart';
import '../services/concept_widget_service.dart';
import '../widgets/concept_mcq_card.dart';
import '../widgets/concept_topic_scaffold.dart';

/// One Confusion Buster subtopic: two things students mix up, put side by side.
///
/// The order is the teaching order. First the pair (what is being confused),
/// then one anchoring line that settles it, then the criterion-by-criterion
/// table, then the exceptions where the neat split breaks, and finally ten
/// drill questions. Nothing is scored and nothing is stored beyond the fact
/// that this subtopic was opened, so the ten questions are there to check
/// reading, not to grade.
class ConfusionBusterTopicScreen extends StatefulWidget {
  const ConfusionBusterTopicScreen({super.key, required this.subtopic});

  final ConceptSubtopic subtopic;

  /// Confusion Buster reads as indigo; Trap to Truth as burnt orange, so the
  /// two widgets never look like the same screen in a different colour.
  static const Color accent = Color(0xFF7C3AED);

  @override
  State<ConfusionBusterTopicScreen> createState() =>
      _ConfusionBusterTopicScreenState();
}

class _ConfusionBusterTopicScreenState
    extends State<ConfusionBusterTopicScreen> {
  int _answered = 0;
  int _correct = 0;

  /// Bumping this rebuilds the question list from scratch, which is what
  /// "play it again" means here: fresh reveals, fresh tally, nothing stored.
  int _attempt = 0;
  String _masterNote = '';
  int _streak = 0;

  void _register(bool wasCorrect, int total) {
    final finishes = total > 0 && _answered + 1 >= total;
    setState(() {
      _answered += 1;
      if (wasCorrect) _correct += 1;
    });
    if (wasCorrect) HapticFeedback.lightImpact();
    if (finishes) _celebrate();
  }

  Future<void> _celebrate() async {
    HapticFeedback.mediumImpact();
    final fresh = await ConceptWidgetService.markMastered(
      ConceptWidgetKind.confusionBuster,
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
    return ConceptTopicScaffold<ConfusionBuster>(
      kind: ConceptWidgetKind.confusionBuster,
      accent: ConfusionBusterTopicScreen.accent,
      subtopic: widget.subtopic,
      loader: () => ConceptWidgetService.fetchConfusionBuster(widget.subtopic),
      builder: _body,
    );
  }

  Widget _body(
    BuildContext context,
    ConfusionBuster data,
    ConceptLanguage language,
  ) {
    const accent = ConfusionBusterTopicScreen.accent;
    final header = data.header;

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

        // 1. The pair.
        const SizedBox(height: 18),
        _PairHeader(data: data, language: language, accent: accent),

        // 2. The anchor line.
        if (data.quickAnchor.isNotEmpty) ...<Widget>[
          ConceptSectionTitle(
            title: language == ConceptLanguage.hi
                ? 'एक लाइन में फर्क'
                : 'The line that settles it',
            accent: accent,
            icon: Icons.push_pin_rounded,
          ),
          ConceptCard(
            borderColor: accent.withValues(alpha: 0.30),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.format_quote_rounded, size: 20, color: accent),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    data.quickAnchor,
                    style: const TextStyle(
                      fontSize: 13.8,
                      height: 1.55,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 3. The comparison table.
        if (data.comparisonRows.isNotEmpty) ...<Widget>[
          ConceptSectionTitle(
            title: language == ConceptLanguage.hi
                ? 'तुलना तालिका'
                : 'Comparison table',
            accent: accent,
            icon: Icons.table_rows_rounded,
            trailing: Text(
              '${data.comparisonRows.length} rows',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: accent.withValues(alpha: 0.75),
              ),
            ),
          ),
          _ComparisonTable(data: data, language: language, accent: accent),
        ],

        // 4. The exceptions.
        if (data.exceptionAlerts.isNotEmpty) ...<Widget>[
          ConceptSectionTitle(
            title: language == ConceptLanguage.hi
                ? 'यहाँ फँसाव है'
                : 'Where the trap is',
            accent: const Color(0xFFB45309),
            icon: Icons.warning_amber_rounded,
          ),
          for (final alert in data.exceptionAlerts)
            _AlertRow(text: alert, accent: const Color(0xFFB45309)),
        ],

        // 5. Ten drill questions.
        ConceptSectionTitle(
          title: language == ConceptLanguage.hi ? 'ड्रिल' : 'Drill',
          accent: accent,
          icon: Icons.quiz_rounded,
          trailing: _Tally(
            answered: _answered,
            total: data.drillMcqs.length,
            correct: _correct,
            accent: accent,
          ),
        ),
        for (int i = 0; i < data.drillMcqs.length; i++)
          ConceptMcqCard(
            question: data.drillMcqs[i],
            language: language,
            accent: accent,
            position: '${i + 1} / ${data.drillMcqs.length}',
            onAnswered: (wasCorrect) =>
                _register(wasCorrect, data.drillMcqs.length),
          ),

        if (data.drillMcqs.isNotEmpty && _answered >= data.drillMcqs.length)
          ConceptMasteryCard(
            language: language,
            accent: accent,
            correct: _correct,
            total: data.drillMcqs.length,
            recap: firstSentence(data.quickAnchor),
            note: _masterNote,
            streakDays: _streak,
            nextLine: language == ConceptLanguage.hi
                ? 'अगला टॉपिक कल खुलेगा — कार्ड पर मिलेगा।'
                : 'The next topic unlocks tomorrow — it will be on your card.',
            onReplay: () => setState(() {
              _attempt += 1;
              _answered = 0;
              _correct = 0;
              _masterNote = '';
            }),
          ),

        const SizedBox(height: 6),
        Center(
          child: Text(
            language == ConceptLanguage.hi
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

/// "A vs B" — the two things the subtopic separates.
class _PairHeader extends StatelessWidget {
  const _PairHeader({
    required this.data,
    required this.language,
    required this.accent,
  });

  final ConfusionBuster data;
  final ConceptLanguage language;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final a = data.pairA(language);
    final b = data.pairB(language);
    if (a.isEmpty && b.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.34), accent),
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          _Side(label: a, fallback: '—'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              ),
              child: const Text(
                'VS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          _Side(label: b, fallback: '—'),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.label, required this.fallback});

  final String label;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        label.isNotEmpty ? label : fallback,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14.5,
          height: 1.34,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Criteria | A | B. Column widths follow the header so the three columns line
/// up down the whole table.
class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({
    required this.data,
    required this.language,
    required this.accent,
  });

  final ConfusionBuster data;
  final ConceptLanguage language;
  final Color accent;

  static const int _criteriaFlex = 27;
  static const int _sideFlex = 37;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE6E2F0);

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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Expanded(
                  flex: _criteriaFlex,
                  child: Text(
                    'Criteria',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Expanded(
                  flex: _sideFlex,
                  child: _headCell(data.pairA(language)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: _sideFlex,
                  child: _headCell(data.pairB(language)),
                ),
              ],
            ),
          ),
          for (int i = 0; i < data.comparisonRows.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: _criteriaFlex,
                    child: Text(
                      data.comparisonRows[i].criteria,
                      style: TextStyle(
                        fontSize: 11.8,
                        height: 1.36,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: _sideFlex,
                    child: _bodyCell(data.comparisonRows[i].a, context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: _sideFlex,
                    child: _bodyCell(data.comparisonRows[i].b, context),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _headCell(String text) => Text(
        text.isEmpty ? '—' : text,
        style: const TextStyle(
          fontSize: 11.8,
          height: 1.3,
          fontWeight: FontWeight.w900,
        ),
      );

  Widget _bodyCell(String text, BuildContext context) => Text(
        text.isEmpty ? '—' : text,
        style: TextStyle(
          fontSize: 11.8,
          height: 1.38,
          fontWeight: FontWeight.w500,
          color: text.isEmpty
              ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35)
              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.9),
        ),
      );
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, size: 16, color: accent),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.8,
                height: 1.48,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.92),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The live "3 / 10" read-out. It is widget state: leaving the screen forgets
/// it, because these widgets are not tests.
class _Tally extends StatelessWidget {
  const _Tally({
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
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: accent,
        ),
      ),
    );
  }
}
