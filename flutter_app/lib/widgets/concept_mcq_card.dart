import 'package:flutter/material.dart';

import '../models/concept_widget_models.dart';

/// One reveal-style multiple choice question, shared by both concept widgets.
///
/// Deliberately not the CBT engine: there is no timer, no negative marking and
/// no stored result. Tapping an option reveals the answer and the explanation
/// immediately, which is what makes these widgets a five-minute revision tool
/// rather than another mock test.
///
/// The parent gets a single [onAnswered] callback so it can keep an ephemeral
/// "7 / 8 correct" tally in its own state. That tally is never persisted.
class ConceptMcqCard extends StatefulWidget {
  const ConceptMcqCard({
    super.key,
    required this.question,
    required this.language,
    required this.onAnswered,
    this.position,
    this.accent = const Color(0xFF6D28D9),
    this.compact = false,
  });

  final ConceptMcq question;
  final ConceptLanguage language;
  final ValueChanged<bool> onAnswered;

  /// Optional "3 / 10" style label shown above the stem.
  final String? position;

  /// Widget accent, so Confusion Buster and Trap to Truth read differently.
  final Color accent;

  /// Tighter padding for the rapid-fire list.
  final bool compact;

  @override
  State<ConceptMcqCard> createState() => _ConceptMcqCardState();
}

class _ConceptMcqCardState extends State<ConceptMcqCard> {
  int? _picked;
  bool _revealed = false;

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _surface =>
      _isDark ? const Color(0xFF1B1B22) : Colors.white;

  Color get _border =>
      _isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE6E2F0);

  void _pick(int index) {
    if (_revealed) return;
    setState(() {
      _picked = index;
      _revealed = true;
    });
    widget.onAnswered(index == widget.question.answer);
  }

  @override
  void didUpdateWidget(covariant ConceptMcqCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new question in the same slot (the list rebuilds by position) starts
    // from a clean reveal state instead of showing the previous answer.
    if (oldWidget.question.pId != widget.question.pId) {
      setState(() {
        _picked = null;
        _revealed = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final options = question.options(widget.language);
    final pad = widget.compact ? 13.0 : 16.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      padding: EdgeInsets.all(pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.position != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                widget.position!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: widget.accent,
                ),
              ),
            ),
          Text(
            question.question(widget.language),
            style: TextStyle(
              fontSize: widget.compact ? 14.5 : 15.5,
              height: 1.42,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 11),
          for (int i = 0; i < options.length; i++) ...<Widget>[
            _option(i, options[i]),
            if (i != options.length - 1) const SizedBox(height: 8),
          ],
          if (_revealed) ...<Widget>[
            const SizedBox(height: 12),
            _explanation(),
          ],
        ],
      ),
    );
  }

  Widget _option(int index, String label) {
    final isAnswer = index == widget.question.answer;
    final isPicked = index == _picked;

    Color background = _isDark
        ? Colors.white.withValues(alpha: 0.04)
        : const Color(0xFFF7F5FC);
    Color border = _border;
    Color text = Theme.of(context).colorScheme.onSurface;
    IconData? mark;
    Color markColor = widget.accent;

    if (_revealed) {
      if (isAnswer) {
        background = const Color(0xFF16A34A).withValues(alpha: _isDark ? 0.20 : 0.11);
        border = const Color(0xFF16A34A);
        mark = Icons.check_circle_rounded;
        markColor = const Color(0xFF16A34A);
      } else if (isPicked) {
        background = const Color(0xFFDC2626).withValues(alpha: _isDark ? 0.20 : 0.10);
        border = const Color(0xFFDC2626);
        mark = Icons.cancel_rounded;
        markColor = const Color(0xFFDC2626);
      } else {
        text = text.withValues(alpha: 0.55);
      }
    }

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _revealed ? null : () => _pick(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: isAnswer || isPicked ? 1.4 : 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 21,
                height: 21,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mark != null
                      ? markColor.withValues(alpha: 0.16)
                      : widget.accent.withValues(alpha: 0.10),
                ),
                child: mark != null
                    ? Icon(mark, size: 14, color: markColor)
                    : Text(
                        String.fromCharCode(65 + index),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: widget.accent,
                        ),
                      ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.38,
                    color: text,
                    fontWeight: _revealed && isAnswer
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _explanation() {
    final text = widget.question.explanation;
    final correct = widget.question.correctOption;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.accent.withValues(alpha: _isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                _picked == widget.question.answer
                    ? Icons.verified_rounded
                    : Icons.lightbulb_rounded,
                size: 15,
                color: widget.accent,
              ),
              const SizedBox(width: 6),
              Text(
                _picked == widget.question.answer ? 'Correct' : 'Why',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: widget.accent,
                ),
              ),
            ],
          ),
          if (text.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.88),
              ),
            ),
          ] else if (correct.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              correct,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
          ],
        ],
      ),
    );
  }
}
