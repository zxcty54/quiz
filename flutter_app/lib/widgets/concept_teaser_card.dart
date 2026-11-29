import 'package:flutter/material.dart';

import '../models/concept_widget_models.dart';
import '../screens/concept_hub_screen.dart';
import '../services/concept_widget_service.dart';

/// The two fast-track concept cards on the home tab.
///
/// They are siblings, not one card in two colours: [TrapToTruthTeaserCard]
/// walks into a trap question before it explains the topic, and
/// [ConfusionBusterTeaserCard] puts two confusable names side by side. Each
/// teases one topic a day, picked from the bundled index so the card paints on
/// a first launch with no network at all. The hidden line behind the tap is the
/// only part that needs the network, and a failed fetch still leaves both
/// buttons working.
///
/// Neither card scores anything. The "N / 206 dekhe" bar is a seen-marker.
class TrapToTruthTeaserCard extends StatelessWidget {
  const TrapToTruthTeaserCard({super.key, required this.isDarkMode});

  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    return _ConceptTeaserCard(
      kind: ConceptWidgetKind.trapToTruth,
      isDarkMode: isDarkMode,
      pickStep: 1,
      pickOffset: 0,
      eyebrow: '🪤  TRAP TO TRUTH',
      structureLine: '2 trap  •  topic clear  •  8 rapid  •  5 min',
      hiddenTag: 'PEHLE TRAP, PHIR SACH',
      hiddenHint: 'Andar ek aisa sawaal hai jisme do mein se ek statement galat '
          'lebel lekar baitha hai.',
      revealTag: 'ASLI BAAT',
      revealAction: 'Sach dekhein',
      primaryLabel: 'Topic clear karein',
      revealLoader: (subtopic) async {
        final data = await ConceptWidgetService.fetchTrapToTruth(subtopic);
        return data == null ? null : data.truthTheory.hook;
      },
    );
  }
}

/// See [TrapToTruthTeaserCard] for how the pair behaves.
class ConfusionBusterTeaserCard extends StatelessWidget {
  const ConfusionBusterTeaserCard({super.key, required this.isDarkMode});

  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    return _ConceptTeaserCard(
      kind: ConceptWidgetKind.confusionBuster,
      isDarkMode: isDarkMode,
      // A different stride through the same 206 topics, so the two cards on one
      // home screen never tease the same subtopic.
      pickStep: 5,
      pickOffset: 3,
      eyebrow: '⚖️  CONFUSION BUSTER',
      structureLine: 'X vs Y  •  table  •  exceptions  •  10 drill  •  5 min',
      hiddenTag: 'DO NAAM, EK FARK',
      hiddenHint: 'Do concepts jo exam mein ek jaise lagte hain. Ek line mein '
          'fark chhupa hai.',
      revealTag: 'EK LINE MEIN FARAK',
      revealAction: 'Farak dekhein',
      primaryLabel: 'Farak padhein',
      revealLoader: (subtopic) async {
        final data = await ConceptWidgetService.fetchConfusionBuster(subtopic);
        return data == null ? null : data.quickAnchor;
      },
    );
  }
}

class _ConceptTeaserCard extends StatefulWidget {
  const _ConceptTeaserCard({
    required this.kind,
    required this.isDarkMode,
    required this.pickStep,
    required this.pickOffset,
    required this.eyebrow,
    required this.structureLine,
    required this.hiddenTag,
    required this.hiddenHint,
    required this.revealTag,
    required this.revealAction,
    required this.primaryLabel,
    required this.revealLoader,
  });

  final ConceptWidgetKind kind;
  final bool isDarkMode;

  /// Today's pick walks the index in steps of [pickStep] from [pickOffset], so
  /// the two widgets show different topics on the same day.
  final int pickStep;
  final int pickOffset;

  final String eyebrow;
  final String structureLine;
  final String hiddenTag;
  final String hiddenHint;
  final String revealTag;
  final String revealAction;
  final String primaryLabel;

  /// Pulls the one line the card hides. Returns null when it could not be
  /// fetched, which the card survives.
  final Future<String?> Function(ConceptSubtopic subtopic) revealLoader;

  @override
  State<_ConceptTeaserCard> createState() => _ConceptTeaserCardState();
}

class _ConceptTeaserCardState extends State<_ConceptTeaserCard> {
  ConceptIndex _index = ConceptIndex.empty(ConceptWidgetKind.confusionBuster);
  ConceptLanguage _language = ConceptLanguage.en;
  Set<String> _seen = <String>{};
  bool _loading = true;

  bool _revealed = false;
  bool _fetching = false;
  String? _revealLine;
  bool _fetchFailed = false;

  Color get _accent => ConceptHubScreen.accentFor(widget.kind);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final index = await ConceptWidgetService.loadIndex(widget.kind);
    final language = await ConceptWidgetService.language();
    final seen = await ConceptWidgetService.seenIds(widget.kind);
    if (!mounted) return;
    setState(() {
      _index = index;
      _language = language;
      _seen = seen;
      _loading = false;
    });
  }

  /// Stable for the whole day, different tomorrow.
  ConceptSubtopic? get _todaysPick {
    final all = _index.allSubtopics;
    if (all.isEmpty) return null;
    final now = DateTime.now();
    final epochDay = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(2024))
        .inDays;
    final index = _mod(epochDay * widget.pickStep + widget.pickOffset, all.length);
    return all[index];
  }

  static int _mod(int value, int span) => ((value % span) + span) % span;

  Future<void> _reveal(ConceptSubtopic pick) async {
    if (_revealed || _fetching) return;
    setState(() => _fetching = true);
    final line = await widget.revealLoader(pick);
    if (!mounted) return;
    setState(() {
      _fetching = false;
      _revealed = true;
      _revealLine = _firstSentence(line ?? '');
      _fetchFailed = _revealLine == null || _revealLine!.isEmpty;
    });
  }

  /// The teaser shows one sentence, not the whole paragraph.
  static String? _firstSentence(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final cut = trimmed.indexOf('. ');
    final sentence = (cut > 40 ? trimmed.substring(0, cut + 1) : trimmed).trim();
    return sentence.length > 210 ? '${sentence.substring(0, 207).trim()}…' : sentence;
  }

  Future<void> _openTopic(ConceptSubtopic pick) async {
    ConceptHubScreen.openSubtopic(context, widget.kind, pick);
    // The topic screen writes the seen-marker on open; re-read it when the
    // student comes back so the bar on this card moves.
    final seen = await ConceptWidgetService.seenIds(widget.kind);
    if (!mounted) return;
    setState(() => _seen = seen);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.shrink();
    final pick = _todaysPick;
    if (pick == null) return const SizedBox.shrink();

    final accent = _accent;
    final deep = Color.alphaBlend(Colors.black.withValues(alpha: 0.42), accent);
    final location = _index.locationOf(pick.id);
    final subjectTitle = location?.subject.title(_language) ?? '';
    final total = _index.subtopicCount;
    final seenCount = _seen.length;
    final progress = total == 0 ? 0.0 : seenCount / total;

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
            color: deep.withValues(alpha: widget.isDarkMode ? 0.42 : 0.26),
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
                children: <Widget>[
                  Text(
                    widget.eyebrow,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  const Spacer(),
                  if (subjectTitle.isNotEmpty)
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
                        subjectTitle.toUpperCase(),
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                pick.title(_language),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.28,
                  letterSpacing: -0.3,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.structureLine,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: Colors.white.withValues(alpha: 0.84),
                ),
              ),
              const SizedBox(height: 11),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _revealed ? _revealBlock() : _hiddenBlock(pick),
              ),
              _progressRow(pick, total, seenCount, progress),
              const SizedBox(height: 11),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _primaryButton(
                      label: widget.primaryLabel,
                      onTap: () => _openTopic(pick),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ghostButton(
                    label: 'Sab $total topics',
                    onTap: () async {
                      ConceptHubScreen.open(context, widget.kind);
                      final seen =
                          await ConceptWidgetService.seenIds(widget.kind);
                      if (!mounted) return;
                      setState(() => _seen = seen);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hiddenBlock(ConceptSubtopic pick) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.hiddenTag,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.hiddenHint,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              height: 1.42,
              color: Colors.white.withValues(alpha: 0.97),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _fetching ? null : () => _reveal(pick),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_fetching)
                  const SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  const Icon(Icons.visibility_rounded, size: 13, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  _fetching ? 'La rahe hain…' : widget.revealAction,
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

  Widget _revealBlock() {
    final line = _revealLine;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _fetchFailed ? 'ABHI NAHI MILA' : widget.revealTag,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _fetchFailed
                ? 'Line download nahi hui. Topic kholiye — wahan retry milega.'
                : line!,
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

  Widget _progressRow(ConceptSubtopic pick, int total, int seenCount, double progress) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '$seenCount / $total dekhe',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
              const Spacer(),
              if (_seen.contains(pick.id))
                Text(
                  'Yeh padh chuke ✓',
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
              value: progress,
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

  Widget _primaryButton({required String label, required VoidCallback onTap}) {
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

  Widget _ghostButton({required String label, required VoidCallback onTap}) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
        ),
      ),
    );
  }
}
