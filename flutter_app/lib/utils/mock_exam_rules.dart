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
  /// Zero-based index for a dedicated skip option; it must be the last option.
  final int skipIndex;
  final String skipLabelEn;
  final String skipLabelHi;

  const MockExamRules(this.id, this.label, this.correctMarks, this.wrongPenalty,
      this.fullMinutes, {this.explicitSkip = false, this.provisional = false,
      this.blankPenaltyOverride, this.sectionalMinutes = 25, this.skipIndex = 4,
      this.skipLabelEn = 'Not Attempted', this.skipLabelHi = 'प्रयास नहीं किया गया'});

  String get skipLetter => String.fromCharCode(65 + skipIndex);

  bool isSkipLabel(String label) {
    final text = label.trim().toLowerCase();
    return text == skipLabelEn.trim().toLowerCase() || text == skipLabelHi.trim().toLowerCase() ||
        text.contains('not attempt') || text.contains('unattempt') ||
        text.contains('उत्तर नहीं') || text.contains('प्रयास नहीं');
  }

  bool supportsOptions(List<String> options, int answerIndex) {
    if (!explicitSkip) return true;
    if (answerIndex < 0 || answerIndex >= skipIndex) return false;
    if (options.length == skipIndex) return true;
    return options.length == skipIndex + 1 && isSkipLabel(options[skipIndex]);
  }

  List<String> displayOptions(List<String> original, {required bool hindi, required int answerIndex}) {
    final options = List<String>.from(original);
    if (explicitSkip && options.length == skipIndex) {
      options.add(hindi ? skipLabelHi : skipLabelEn);
    } else if (!explicitSkip && options.length > 1 && answerIndex < options.length - 1 && isSkipLabel(options.last)) {
      options.removeLast();
    }
    return options;
  }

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
