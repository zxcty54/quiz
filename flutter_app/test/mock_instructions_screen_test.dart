import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/utils/mock_exam_rules.dart';
import '../lib/widgets/mock_instructions_screen.dart';

void main() {
  testWidgets('BPSC instructions show configured scoring and start action', (tester) async {
    var started = false;
    await tester.pumpWidget(MaterialApp(home: MockInstructionsScreen(
      testTitle: 'BPSC Full', questionCount: 113, remainingSeconds: 7200,
      rules: MockExamRules.bpsc, rulesSource: 'Online', isResuming: false,
      onStart: () => started = true,
    )));
    expect(find.text('113'), findsOneWidget);
    expect(find.text('120 min 00 sec'), findsOneWidget);
    expect(find.text('+1 marks'), findsOneWidget);
    expect(find.text('-1/3 marks'), findsOneWidget);
    expect(find.text('Unanswered / blank: -1/3 marks per question.'), findsOneWidget);
    expect(find.text('Selecting option E (skip / not attempted): no penalty.'), findsOneWidget);
    expect(started, isFalse);
    await tester.tap(find.text('Start Test'));
    expect(started, isTrue);
  });

  testWidgets('resume uses given snapshot rules and remaining time', (tester) async {
    const snapshot = MockExamRules('old', 'Saved profile', 2, 0.5, 60,
        blankPenaltyOverride: 0.25, provisional: true, explicitSkip: true, skipIndex: 5);
    await tester.pumpWidget(MaterialApp(home: MockInstructionsScreen(
      testTitle: 'Saved', questionCount: 3, remainingSeconds: 99,
      rules: snapshot, rulesSource: 'Saved', isResuming: true, onStart: () {},
    )));
    expect(find.text('1 min 39 sec'), findsOneWidget);
    expect(find.text('-0.5 marks'), findsOneWidget);
    expect(find.text('Unanswered / blank: -0.25 marks per question.'), findsOneWidget);
    expect(find.text('Selecting option F (skip / not attempted): no penalty.'), findsOneWidget);
    expect(find.text('Resume Test'), findsOneWidget);
  });

  testWidgets('no penalty is accurately displayed', (tester) async {
    await tester.pumpWidget(MaterialApp(home: MockInstructionsScreen(
      testTitle: 'Constable', questionCount: 100, remainingSeconds: 1500,
      rules: MockExamRules.constable, rulesSource: 'Built-in', isResuming: false, onStart: () {},
    )));
    expect(find.text('No penalty'), findsOneWidget);
    expect(find.text('Unanswered / blank: no penalty.'), findsOneWidget);
    expect(find.text('No separate skip option applies to this test.'), findsOneWidget);
  });
}
