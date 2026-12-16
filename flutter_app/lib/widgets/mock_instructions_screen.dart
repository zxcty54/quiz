import 'package:flutter/material.dart';

import '../utils/mock_exam_rules.dart';

/// The rules displayed here are the same resolved (or saved) rules used to score.
class MockInstructionsScreen extends StatelessWidget {
  final String testTitle;
  final int questionCount;
  final int remainingSeconds;
  final MockExamRules rules;
  final String rulesSource;
  final bool isResuming;
  final VoidCallback onStart;

  const MockInstructionsScreen({
    super.key,
    required this.testTitle,
    required this.questionCount,
    required this.remainingSeconds,
    required this.rules,
    required this.rulesSource,
    required this.isResuming,
    required this.onStart,
  });

  static String _marks(double value) {
    if ((value - 1 / 3).abs() < 1e-9) return '1/3';
    if ((value - 2 / 3).abs() < 1e-9) return '2/3';
    return value == value.roundToDouble() ? value.toInt().toString() : value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = remainingSeconds ~/ 60;
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    final blankPenalty = rules.blankPenaltyOverride ?? (rules.explicitSkip ? rules.wrongPenalty : 0);
    final blankText = blankPenalty > 0
        ? 'Unanswered / blank: -${_marks(blankPenalty)} marks per question.'
        : 'Unanswered / blank: no penalty.';
    final skipText = rules.explicitSkip
        ? 'Selecting option ${rules.skipLetter} (skip / not attempted): no penalty.'
        : 'No separate skip option applies to this test.';
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFEAF3FF),
        foregroundColor: const Color(0xFF174B91),
        elevation: 0,
        title: const Text('MOCKTESTER', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 1.2)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(children: [
              Expanded(child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('BEFORE YOU BEGIN', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w800, letterSpacing: 1.1, fontSize: 11)),
                  const SizedBox(height: 8),
                  const Text('Test instructions', style: TextStyle(color: Color(0xFF113C78), fontSize: 27, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(testTitle, style: const TextStyle(color: Color(0xFF385F92), fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 5),
                  Text('${rules.label}${isResuming ? ' - Resuming saved attempt' : ''}', style: const TextStyle(color: Color(0xFF557398), fontSize: 13)),
                  const SizedBox(height: 22),
                  Row(children: [
                    Expanded(child: _StatCard('Questions', '$questionCount', const Color(0xFFF1F7FF), const Color(0xFF174B91))),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(isResuming ? 'Time remaining' : 'Time available', '$minutes min $seconds sec', const Color(0xFFF1F7FF), const Color(0xFF174B91))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _StatCard('Correct answer', '+${_marks(rules.correctMarks)} marks', const Color(0xFFEDF9F4), const Color(0xFF087C53))),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard('Wrong answer', rules.wrongPenalty == 0 ? 'No penalty' : '-${_marks(rules.wrongPenalty)} marks', const Color(0xFFFFF3F2), const Color(0xFFC94648))),
                  ]),
                  const SizedBox(height: 24),
                  const Text('TEST INSTRUCTIONS', style: TextStyle(color: Color(0xFF214D86), fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                  const SizedBox(height: 8),
                  _InstructionLine(blankText),
                  _InstructionLine(skipText),
                  const _InstructionLine('Use the question palette to navigate and select your answer.'),
                  const _InstructionLine('The test submits automatically when time runs out. You may submit earlier.'),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(12)),
                    child: Text('Rules: $rulesSource${rules.provisional ? ' - Reference only; verify the official notice.' : ''}\n${isResuming ? 'Your saved answers, remaining time and marking rules will be used.' : 'The timer starts when you select Start Test.'}', style: const TextStyle(color: Color(0xFF44658C), fontSize: 12, height: 1.5)),
                  ),
                ]),
              )),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
                  onPressed: onStart,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(isResuming ? 'Resume Test' : 'Start Test', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                )),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color background;
  final Color foreground;
  const _StatCard(this.label, this.value, this.background, this.foreground);
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 86),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Color(0xFF557398), fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w800)),
    ]),
  );
}

class _InstructionLine extends StatelessWidget {
  final String text;
  const _InstructionLine(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(padding: EdgeInsets.only(top: 5), child: Icon(Icons.circle, size: 7, color: Color(0xFF4381E6))),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF385A80), fontSize: 14, height: 1.45))),
    ]),
  );
}
