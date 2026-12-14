/// Raw-marking profiles for the mock's identified exam and stage.
/// These do not calculate normalised marks or real examination cutoffs.
class MockExamRules {
  final String id;
  final String label;
  final double correctMarks;
  final double wrongPenalty;
  final bool explicitSkip;
  final int fullMinutes;
  final bool provisional;
  final double? blankPenaltyOverride;
  final int sectionalMinutes;

  const MockExamRules(this.id, this.label, this.correctMarks, this.wrongPenalty,
      this.fullMinutes, {this.explicitSkip = false, this.provisional = false,
      this.blankPenaltyOverride, this.sectionalMinutes = 25});

  double score(int correct, int wrong, int blank) =>
      correct * correctMarks - wrong * wrongPenalty -
      blank * (blankPenaltyOverride ?? (explicitSkip ? wrongPenalty : 0));

  static const bpsc = MockExamRules('bpsc', 'BPSC CCE Prelims (E option)', 1, 1 / 3, 120, explicitSkip: true);
  // The supplied AEDO notice gives 150 prelim marks but not the question count.
  static const aedo = MockExamRules('aedo', 'AEDO Prelims (+1 reference; E option)', 1, 1 / 3, 120, explicitSkip: true, provisional: true);
  static const rrb = MockExamRules('rrb', 'RRB CBT', 1, 1 / 3, 90);
  static const alp = MockExamRules('alp', 'RRB ALP CBT-1', 1, 1 / 3, 60);
  static const sscCgl = MockExamRules('ssc_cgl', 'SSC CGL Tier 1', 2, 0.5, 60);
  static const sscGd = MockExamRules('ssc_gd', 'SSC GD CBE', 2, 0.25, 60);
  static const bssc = MockExamRules('bssc', 'BSSC Prelims', 4, 1, 135);
  static const ldc = MockExamRules('ldc', 'LDC: Inter-level reference (unverified)', 4, 1, 135, provisional: true);
  static const amin = MockExamRules('amin', 'Amin: DLRS reference (unverified)', 4, 1, 135, provisional: true);
  static const btsc = MockExamRules('btsc', 'BTSC Hostel Manager CBT', 2, 0.5, 120);
  static const si = MockExamRules('si', 'Bihar SI Prelims', 2, 0.2, 120);
  static const constable = MockExamRules('constable', 'Bihar Police Constable written', 1, 0, 120);
  static const generic = MockExamRules('generic', 'Practice marking', 1, 0.25, 25, provisional: true);

  static bool isShared(String path) => path.toLowerCase().contains('sectional_mock/ssc_cgl_ntpc/');

  static MockExamRules forPath(String path, {String? sharedProfile}) {
    final p = path.toLowerCase();
    if (isShared(p)) return sharedProfile == 'rrb' ? rrb : sscCgl;
    if (p.contains('sectional_mock/bpsc/aedo/')) return aedo;
    if (p.contains('sectional_mock/bpsc/')) return bpsc;
    if (p.contains('sectional_mock/bssc/ldc/')) return ldc;
    if (p.contains('sectional_mock/bssc/') || p.contains('sectional_mock/bssc_')) return bssc;
    if (p.contains('sectional_mock/btsc/')) return btsc;
    if (p.contains('sectional_mock/bihar_si/')) return si;
    if (p.contains('sectional_mock/bihar_constable/')) return constable;
    if (p.contains('sectional_mock/bihar_amin/') || p.contains('sectional_mock/bihar-amin/')) return amin;
    if (p.contains('sectional_mock/rrb/alp/')) return alp;
    if (p.contains('sectional_mock/rrb/')) return rrb;
    if (p.contains('sectional_mock/ssc/gd/')) return sscGd;
    if (p.contains('sectional_mock/ssc/cgl/')) return sscCgl;
    // Preserve the existing behaviour for custom/batch tests and legacy paths.
    if (p.contains('bssc')) return bssc;
    if (p.contains('bpsc')) return const MockExamRules('legacy_bpsc', 'Practice marking', 1, 0.33, 25, provisional: true);
    if (p.contains('bihar_si')) return const MockExamRules('legacy_si', 'Practice marking', 2, 0.4, 25, provisional: true);
    return generic;
  }

  static bool isFull(String path) => path.toLowerCase().contains('/full/') || path.toLowerCase().contains('/aedo/prelims/');
}
