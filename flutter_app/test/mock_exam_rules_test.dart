import 'package:flutter_test/flutter_test.dart';
import '../lib/utils/mock_exam_rules.dart';
import '../lib/services/cbt_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('BPSC applies exact one third to wrong and blank, not E', () {
    final rules = MockExamRules.forPath('sectional_mock/bpsc/aedo/prelims/set1.json');
    expect(rules.explicitSkip, isTrue);
    expect(rules.provisional, isTrue);
    expect(rules.score(10, 2, 1), closeTo(9, 1e-10));
    expect(rules.score(0, 0, 3), closeTo(-1, 1e-10));
    expect(MockExamRules.forPath('sectional_mock/bpsc/cce/full/set1.json').explicitSkip, isTrue);
  });
  test('paths select the right profile and full timer', () {
    final cases = <String, MockExamRules>{
      'sectional_mock/bihar_si/full/set1.json': MockExamRules.si,
      'sectional_mock/bihar_constable/full/set1.json': MockExamRules.constable,
      'sectional_mock/rrb/alp/full/set1.json': MockExamRules.alp,
      'sectional_mock/rrb/ntpc_graduate/full/set1.json': MockExamRules.rrb,
      'sectional_mock/ssc/gd/full/set1.json': MockExamRules.sscGd,
      'sectional_mock/ssc/cgl/full/set1.json': MockExamRules.sscCgl,
      'sectional_mock/bssc/inter/full/set1.json': MockExamRules.bssc,
      'sectional_mock/btsc/hostel_manager/full/set1.json': MockExamRules.btsc,
      'sectional_mock/bssc/ldc/full/set1.json': MockExamRules.ldc,
      'sectional_mock/bihar_amin/full/set1.json': MockExamRules.amin,
    };
    cases.forEach((path, expected) {
      expect(MockExamRules.forPath(path), expected);
      expect(MockExamRules.isFull(path), isTrue);
    });
    expect(MockExamRules.si.score(10, 2, 3), closeTo(19.6, 1e-10));
    expect(MockExamRules.constable.score(10, 2, 3), 10);
    expect(MockExamRules.isFull('sectional_mock/rrb/alp/reasoning/set1.json'), isFalse);
    expect(MockExamRules.isFull('sectional_mock/bpsc/aedo/prelims/set1.json'), isTrue);
  });
  test('shared path uses selected exam, not an inferred rule', () {
    const path = 'sectional_mock/ssc_cgl_ntpc/reasoning/set1.json';
    expect(MockExamRules.isShared(path), isTrue);
    expect(MockExamRules.forPath(path, sharedProfile: 'rrb'), MockExamRules.rrb);
    expect(MockExamRules.forPath(path, sharedProfile: 'ssc_cgl'), MockExamRules.sscCgl);
    expect(MockExamRules.rrb.score(10, 3, 5), 9);
    expect(MockExamRules.sscCgl.score(10, 3, 5), 18.5);
  });
  test('in-progress answers including E and shared profile survive resume', () async {
    SharedPreferences.setMockInitialValues({});
    await CbtProgressService.saveProgress(testId: 'test', currentIndex: 1,
      userAnswers: {0: 4, 1: 2}, remainingSeconds: 42, totalQuestions: 3,
      scoringProfile: 'rrb', rulesVersion: 1);
    final saved = await CbtProgressService.getTestStatus('test');
    expect(saved!['parsedUserAnswers'], {0: 4, 1: 2});
    expect(saved['scoringProfile'], 'rrb');
    expect(saved['rulesVersion'], 1);
  });
}
