import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/question_model.dart';
import '../widgets/latex_text.dart';
import '../widgets/cbt_widgets.dart';
import '../services/user_stats_service.dart';
import '../services/cbt_progress_service.dart';
import '../services/mock_rules_service.dart';
import '../utils/subtopic_engine.dart';
import '../utils/mock_exam_rules.dart';
import 'creator_profile_screen.dart';

class SectionalCbtScreen extends StatefulWidget {
  final String testTitle;
  final List<Question> questions;
  final String subFolder;
  final String? creatorHandle;
  final bool isBatchTest;
  final String? batchId;
  final dynamic mockId;

  const SectionalCbtScreen({
    super.key,
    required this.testTitle,
    required this.questions,
    required this.subFolder,
    this.creatorHandle,
    this.isBatchTest = false,
    this.batchId,
    this.mockId,
  });

  @override
  State<SectionalCbtScreen> createState() => _SectionalCbtScreenState();
}

class _SectionalCbtScreenState extends State<SectionalCbtScreen> {
  int _currentIndex = 0;
  int _totalTimeSeconds = 25 * 60;

  Timer? _examTimer;
  Timer? _qTimer;

  bool _isHindi = false;
  bool _preparingRules = true;
  late MockExamRules _rules;
  String? _sharedProfile;
  String _rulesSource = 'Built-in rules';

  bool _isExplicitSkip(int? answer) => _rules.explicitSkip && answer == 4;
  int get _attemptedCount => _userAnswers.values.where((a) => !_isExplicitSkip(a)).length;
  int get _explicitSkipCount => _userAnswers.values.where(_isExplicitSkip).length;
  int get _blankCount => widget.questions.length - _userAnswers.length;
  double get _blankPenalty => _rules.blankPenaltyOverride ?? (_rules.explicitSkip ? _rules.wrongPenalty : 0);

  List<String> _optionsFor(Question q) {
    final options = List<String>.from(q.getOptions(_isHindi));
    if (_rules.explicitSkip && options.length == 4) {
      options.add(_isHindi ? 'उत्तर नहीं देना है' : 'Not attempted');
    }
    // Some content includes an explicit E even when this profile does not use it.
    if (!_rules.explicitSkip && options.length == 5 && q.answerIndex < 4) {
      final last = options.last.toLowerCase();
      if (last.contains('not attempt') || last.contains('unattempt') ||
          last.contains('उत्तर नहीं') || last.contains('प्रयास नहीं')) options.removeLast();
    }
    return options;
  }

  Future<void> _prepareRules() async {
    final saved = await CbtProgressService.getTestStatus(_testKey);
    if (!mounted) return;
    if (MockExamRules.isShared(widget.subFolder)) {
      final savedProfile = saved?['scoringProfile'];
      if (saved?['status'] == 'IN_PROGRESS' && (savedProfile == 'rrb' || savedProfile == 'ssc_cgl')) {
        _sharedProfile = savedProfile as String;
      } else {
        _sharedProfile = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Choose exam marking'),
            content: const Text('This practice set is shared. Choose the exam whose scoring you want.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, 'ssc_cgl'), child: const Text('SSC CGL Tier 1')),
              TextButton(onPressed: () => Navigator.pop(ctx, 'rrb'), child: const Text('RRB NTPC CBT-1')),
            ],
          ),
        );
        if (!mounted) return;
        if (_sharedProfile == null) { Navigator.pop(context); return; }
      }
    }
    final builtIn = MockExamRules.forPath(widget.subFolder, sharedProfile: _sharedProfile);
    final isSectionalPath = widget.subFolder.toLowerCase().startsWith('sectional_mock/');
    final loaded = isSectionalPath && !MockExamRules.isShared(widget.subFolder)
        ? await MockRulesService.load()
        : const LoadedMockRules(null, 'Built-in rules');
    if (!mounted) return;
    final remoteRules = loaded.config?.forPath(widget.subFolder);
    var isFull = remoteRules != null
        ? loaded.config!.isFull(widget.subFolder)
        : MockExamRules.isFull(widget.subFolder);
    _rules = remoteRules ?? builtIn;
    _rulesSource = remoteRules != null || loaded.config == null
        ? loaded.source : 'Built-in rules (no remote profile)';
    if (saved?['status'] == 'IN_PROGRESS') {
      final snapshot = MockRulesService.fromSnapshot(saved?['ruleSnapshot']);
      if (snapshot != null) {
        _rules = snapshot;
        _rulesSource = '${saved?["rulesSource"] ?? "Saved rules"} • resumed';
      } else {
        final restart = await showDialog<bool>(context: context, barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Mock rules have changed'),
            content: const Text('This older attempt has no saved marking profile. Resume with the previous built-in rules and remaining time, or restart using current rules?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Resume old rules')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restart current rules')),
            ],
          ));
        if (!mounted) return;
        if (restart == true) {
          await CbtProgressService.clearProgress(_testKey);
          if (!mounted) return;
        } else {
          _rules = builtIn;
          _rulesSource = 'Previous built-in rules • resumed';
          isFull = MockExamRules.isFull(widget.subFolder);
        }
      }
    }
    if (_rules.explicitSkip) {
      final unsupported = widget.questions.any((q) {
        final options = q.getOptions(false);
        if (q.answerIndex < 0 || q.answerIndex >= 4) return true;
        if (options.length == 4) return false;
        if (options.length != 5) return true;
        final fifth = options[4].toLowerCase();
        return !fifth.contains('not attempt') && !fifth.contains('unattempt') &&
            !fifth.contains('उत्तर नहीं') && !fifth.contains('प्रयास नहीं');
      });
      if (unsupported) {
        await showDialog<void>(context: context, barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Cannot apply BPSC E rule'),
            content: const Text('This set has an incompatible answer format. No score has been calculated.'),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
          ));
        if (mounted) Navigator.pop(context);
        return;
      }
    }
    _totalTimeSeconds = (isFull ? _rules.fullMinutes : _rules.sectionalMinutes) * 60;
    _timeLeft.value = _totalTimeSeconds;
    setState(() => _preparingRules = false);
    await _loadSavedProgressAndStart();
    if (mounted) await _saveCurrentProgressImmediate();
  }

  final Map<int, int> _userAnswers = {};
  final Set<int> _markedForReview = {};
  final Map<int, int> _questionTimers = {};

  bool _isExamSubmitted = false;
  bool _isSubmitting = false;

  // Ghadi ke liye alag notifier — har second sirf ghadi badlegi,
  // poori screen dobara nahi banegi (test ke beech ka jank khatm)
  final ValueNotifier<int> _timeLeft = ValueNotifier<int>(25 * 60);
  bool _isBookmarked = false;

  Map<String, dynamic>? _coachingInfo;

  String get _testKey =>
      widget.mockId?.toString() ?? widget.testTitle;

  @override
  void initState() {
    super.initState();

    _isHindi = widget.subFolder.contains('bssc') ||
        widget.subFolder.contains('bpsc') ||
        widget.subFolder.contains('bihar_si');

    _prepareRules();
    _checkBookmarkStatus();
    _fetchCoachingDetails();
  }

  // ============================================================
  // LOAD SAVED PROGRESS
  // ============================================================

  Future<void> _loadSavedProgressAndStart() async {
    Map<String, dynamic>? saved =
        await CbtProgressService.getTestStatus(_testKey);

    if (saved == null && widget.mockId != null) {
      saved = await CbtProgressService.getTestStatus(
        widget.testTitle,
      );
    }

    if (saved != null && saved['status'] == 'IN_PROGRESS') {
      final progressData = saved;

      if (!mounted) return;

      setState(() {
        final savedIndex = progressData['currentIndex'];
        _currentIndex = savedIndex is int && savedIndex >= 0 && savedIndex < widget.questions.length
            ? savedIndex : 0;

        _totalTimeSeconds =
            progressData['remainingSeconds'] ??
                _totalTimeSeconds;
        _timeLeft.value = _totalTimeSeconds;

        // Review par rakhe sawal bhi wapas lao (pehle resume par gayab ho jate the)
        final rawMarked = progressData['parsedMarkedForReview'];
        if (rawMarked is Set<int>) {
          _markedForReview
            ..clear()
            ..addAll(rawMarked);
        }

        final rawAnswers =
            progressData['parsedUserAnswers'] ??
                progressData['userAnswers'];

        if (rawAnswers is Map) {
          _userAnswers.clear();

          rawAnswers.forEach((key, val) {
            final parsedKey =
                int.tryParse(key.toString());

            final parsedVal =
                int.tryParse(val.toString());

            if (parsedKey != null && parsedVal != null &&
                parsedKey >= 0 && parsedKey < widget.questions.length &&
                parsedVal >= 0 && parsedVal < _optionsFor(widget.questions[parsedKey]).length) {
              _userAnswers[parsedKey] = parsedVal;
            }
          });
        }
      });
    }

    // Resume hue sawal par bookmark ka nishan taja kar lo
    _checkBookmarkStatus();

    _startTimers();
  }

  // ============================================================
  // SAVE PROGRESS
  // ============================================================

  Future<void> _saveCurrentProgressImmediate() async {
    if (_isExamSubmitted) return;

    await CbtProgressService.saveProgress(
      testId: _testKey,
      currentIndex: _currentIndex,
      userAnswers: _userAnswers,
      remainingSeconds: _totalTimeSeconds,
      totalQuestions: widget.questions.length,
      markedForReview: _markedForReview,
      scoringProfile: _sharedProfile,
      rulesVersion: 2,
      ruleSnapshot: MockRulesService.snapshot(_rules),
      rulesSource: _rulesSource,
    );
  }

  // ============================================================
  // COACHING DETAILS
  // ============================================================

  Future<void> _fetchCoachingDetails() async {
    if (widget.isBatchTest ||
        widget.creatorHandle == null ||
        widget.creatorHandle == 'user') {
      return;
    }

    try {
      final res = await Supabase.instance.client
          .from('coachings')
          .select(
            '*, batches(id, batch_name, batch_code)',
          )
          .eq(
            'owner_name',
            widget.creatorHandle!,
          )
          .maybeSingle();

      if (mounted) {
        setState(() {
          _coachingInfo = res;
        });
      }
    } catch (_) {}
  }

  // ============================================================
  // TIMERS
  // ============================================================

  void _startTimers() {
    _examTimer?.cancel();
    _qTimer?.cancel();

    _examTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) return;

        if (_totalTimeSeconds > 0) {
          _totalTimeSeconds--;
          _timeLeft.value =
              _totalTimeSeconds; // sirf ghadi badlegi, poori screen nahi
        } else {
          _submitExam();
        }
      },
    );

    _qTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || _isExamSubmitted) return;

        _questionTimers[_currentIndex] =
            (_questionTimers[_currentIndex] ?? 0) + 1;
      },
    );
  }

  @override
  void dispose() {
    _examTimer?.cancel();
    _qTimer?.cancel();
    _timeLeft.dispose();
    super.dispose();
  }

  // ============================================================
  // OPTION SELECT
  // ============================================================

  void _selectOption(int optionIndex) {
    setState(() {
      _userAnswers[_currentIndex] = optionIndex;
    });

    _saveCurrentProgressImmediate();
  }

  // ============================================================
  // REVIEW
  // ============================================================

  void _toggleReview() {
    setState(() {
      if (_markedForReview.contains(_currentIndex)) {
        _markedForReview.remove(_currentIndex);
      } else {
        _markedForReview.add(_currentIndex);
      }
    });

    _saveCurrentProgressImmediate();
  }

  // ============================================================
  // BOOKMARK
  // ============================================================

  void _checkBookmarkStatus() async {
    if (widget.questions.isEmpty) return;

    final savedList =
        await UserStatsService.getSavedQuestions();

    if (_currentIndex >= widget.questions.length) {
      return;
    }

    final currentQ =
        widget.questions[_currentIndex];

    final String currentText =
        currentQ.getText(_isHindi);

    final bool exists = savedList.any((item) {
      final String qText =
          item['qe'] ?? item['qh'] ?? '';

      return qText == currentText ||
          qText == currentQ.qe;
    });

    if (mounted) {
      setState(() {
        _isBookmarked = exists;
      });
    }
  }

  void _toggleBookmarkQuestion() async {
    if (widget.questions.isEmpty) return;

    final currentQ =
        widget.questions[_currentIndex];

    final Map<String, dynamic> qJson = {
      'qe': currentQ.qe,
      'qh': currentQ.qh,
      'se': currentQ.se,
      'sh': currentQ.sh,
      'oe': currentQ.oe,
      'oh': currentQ.oh,
      'options': currentQ.getOptions(_isHindi),
      'answerIndex': currentQ.answerIndex,
      'explanation': currentQ.explanation,
    };

    final bool saved =
        await UserStatsService.toggleBookmark(qJson);

    if (mounted) {
      setState(() {
        _isBookmarked = saved;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? '📌 Question Bookmarked!'
                : '🗑️ Bookmark Removed',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  // ============================================================
  // SUBMIT EXAM
  // ============================================================

  // Submit se pehle chaukasi — SUBMIT aur FINISH (aakhri sawal) dono ke liye ek hi
  void _showSubmitConfirmDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: const Text("Submit Mock Test?"),
        content: Text(
          "Attempted: $_attemptedCount / ${widget.questions.length}\n"
          "${_rules.explicitSkip ? 'E selected: $_explicitSkipCount; blank: $_blankCount (penalty: ${_rules.blankPenaltyOverride ?? _rules.wrongPenalty} each)' : 'Blank: $_blankCount (penalty: $_blankPenalty each)'}\n"
          "Review par rakhe: ${_markedForReview.length}",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _submitExam();
            },
            child: const Text("Submit 🚀"),
          ),
        ],
      ),
    );
  }

  void _submitExam() async {
    if (_isExamSubmitted || _isSubmitting) return;

    _examTimer?.cancel();
    _qTimer?.cancel();

    HapticFeedback.heavyImpact();

    if (mounted) {
      setState(() {
        // Pehle "result taiyaar ho raha hai" screen — result tab dikhega
        // jab har sawal record ho jayega
        _isSubmitting = true;
      });
    }

    try {

    int correctCount = 0;
    int wrongCount = 0;

    final List<Map<String, dynamic>>
        detailedResponses = [];

    final Map<String, int> topicAttempted = {};
    final Map<String, int> topicCorrect = {};
    final Map<String, int> topicWrong = {};

    for (int i = 0;
        i < widget.questions.length;
        i++) {
      final q = widget.questions[i];

      final userAns = _userAnswers[i];

      final currentOptions =
          _optionsFor(q);

      final bool isCorrect =
          userAns != null &&
              userAns == q.answerIndex;

      final String selectedText =
          userAns != null
              ? currentOptions[userAns]
              : (_rules.explicitSkip ? 'Blank (penalty)' : 'Skipped');

      final String correctText =
          currentOptions[q.answerIndex];

      final String detectedConcept =
          SubtopicEngine.extractSubtopic(
        chapterName: widget.testTitle,
        qe: q.qe,
        qh: q.qh,
        se: q.se,
        sh: q.sh,
      );

      detailedResponses.add({
        'q_no': i + 1,
        'question': q.getText(_isHindi),
        'options': currentOptions,
        'selected_idx': userAns,
        'selected_option': selectedText,
        'correct_idx': q.answerIndex,
        'correct_option': correctText,
        'is_correct': isCorrect,
        'response_status': userAns == null ? 'blank' : (_isExplicitSkip(userAns) ? 'explicit_skip' : (isCorrect ? 'correct' : 'wrong')),
        'time_spent': _questionTimers[i] ?? 0,
        'explanation': q.explanation,
        'subtopic': detectedConcept,
        'topic_tag': q.topicTag,
      });

      // Only attempted questions count here
      if (userAns != null && !_isExplicitSkip(userAns)) {
        topicAttempted[detectedConcept] =
            (topicAttempted[detectedConcept] ?? 0) + 1;

        final int timeSpent =
            _questionTimers[i] ?? 0;

        final String qTextClean =
            q.getText(_isHindi);

        final String currentTestType =
            widget.isBatchTest
                ? 'batch_cbt'
                : 'sectional_cbt';

        if (isCorrect) {
          correctCount++;

          topicCorrect[detectedConcept] =
              (topicCorrect[detectedConcept] ?? 0) + 1;

          await UserStatsService.recordQuestionAttempt(
            isCorrect: true,
            chapterName: widget.testTitle,
            chapterPath: widget.subFolder,
            questionText: qTextClean,
            topicTag: q.topicTag,
            timeTakenSeconds: timeSpent,
            testType: currentTestType,
            deferCloudSync: true,
          );
        } else {
          wrongCount++;

          topicWrong[detectedConcept] =
              (topicWrong[detectedConcept] ?? 0) + 1;

          await UserStatsService.recordQuestionAttempt(
            isCorrect: false,
            chapterName: widget.testTitle,
            chapterPath: widget.subFolder,
            questionText: qTextClean,
            topicTag: q.topicTag,
            timeTakenSeconds: timeSpent,
            testType: currentTestType,
            deferCloudSync: true,
            wrongQuestionJson: {
              'qe': q.qe,
              'qh': q.qh,
              'se': q.se,
              'sh': q.sh,
              'oe': q.oe,
              'oh': q.oh,
              'options': currentOptions,
              'answerIndex': q.answerIndex,
              'explanation': q.explanation,
            },
            userSelectedOption:
                currentOptions[userAns],
          );
        }
      }
    }

    String determinedStrong =
        'Core Concepts Strong';

    String determinedWeak =
        'All Clear (No Critical Traps)';

    int maxWrongs = 0;
    int maxCorrect = 0;

    topicAttempted.forEach(
      (concept, total) {
        final wrong =
            topicWrong[concept] ?? 0;

        final correct =
            topicCorrect[concept] ?? 0;

        if (wrong > maxWrongs) {
          maxWrongs = wrong;

          final int acc =
              total > 0
                  ? ((correct / total) * 100).round()
                  : 0;

          determinedWeak =
              '$concept ($wrong Wrong, $acc% Acc)';
        }

        if (correct > maxCorrect &&
            wrong == 0) {
          maxCorrect = correct;

          determinedStrong =
              '$concept (100% Acc)';
        }
      },
    );

    // 🚀 Poore test ke attempts ek hi batch me Supabase bhejo (100 sawal = 1-2 request)
    await UserStatsService.flushPendingCloudAttempts();

    await UserStatsService.recordMockTest(
      questionsAttempted:
          _attemptedCount,
    );

    final double score = _rules.score(correctCount, wrongCount, _blankCount);

    await CbtProgressService.markCompleted(
      testId: _testKey,
      score: score,
      correct: correctCount,
      wrong: wrongCount,
      total: widget.questions.length,
      rulesVersion: 2,
      scoringProfile: _rules.id,
      ruleSnapshot: MockRulesService.snapshot(_rules),
      rulesSource: _rulesSource,
    );

    final client =
        Supabase.instance.client;

    // ============================================================
    // UPDATE ATTEMPTS COUNT
    // ============================================================

    if (widget.mockId != null) {
      try {
        final String targetTable =
            widget.isBatchTest
                ? 'batch_tests'
                : 'creator_mocks';

        final targetId =
            widget.mockId.toString();

        final current = await client
            .from(targetTable)
            .select('attempts_count')
            .eq('id', targetId)
            .maybeSingle();

        int currentCount = 0;

        if (current != null &&
            current['attempts_count'] != null) {
          currentCount =
              int.tryParse(
                    current['attempts_count']
                        .toString(),
                  ) ??
                  0;
        }

        await client
            .from(targetTable)
            .update({
              'attempts_count':
                  currentCount + 1,
            })
            .eq('id', targetId);
      } catch (e) {
        debugPrint(
          "❌ [CBT_DEBUG] Error updating attempts_count: $e",
        );
      }
    }

    // ============================================================
    // BATCH SUBMISSION
    // ============================================================

    if (widget.isBatchTest &&
        widget.batchId != null) {
      try {
        final prefs =
            await SharedPreferences.getInstance();

        final authUser =
            client.auth.currentUser;

        final authMetaName =
            authUser?.userMetadata?['full_name'] ??
                authUser?.userMetadata?['name'] ??
                authUser?.email
                    ?.split('@')
                    .first;

        final rawName =
            prefs.getString('user_name') ??
                prefs.getString(
                    'custom_aspirant_name') ??
                authMetaName ??
                'Aspirant';

        final rawContact =
            prefs.getString('user_mobile') ??
                prefs.getString(
                    'student_contact_id') ??
                authUser?.phone ??
                '';

        final enrolledBatchCode =
            prefs.getString(
          'user_enrolled_batch_code',
        );

        final bool isEnrolled =
            widget.isBatchTest ||
                (enrolledBatchCode != null &&
                    enrolledBatchCode.isNotEmpty);

        String studentIdentifier =
            rawName;

        if (isEnrolled) {
          studentIdentifier =
              (rawContact.isNotEmpty &&
                      rawContact != 'N/A')
                  ? '$rawName • 🎓 Enrolled (Ph: $rawContact)'
                  : '$rawName • 🎓 Enrolled';
        }

        final double accuracyPct =
            _attemptedCount > 0
                ? (correctCount /
                        _attemptedCount) *
                    100
                : 0.0;

        final Map<String, dynamic>
            submissionData = {
          'batch_id':
              widget.batchId.toString().trim(),
          'test_id':
              widget.mockId?.toString().trim(),
          'student_name': rawName,
          'student_identifier':
              studentIdentifier,
          'score': score,
          'accuracy':
              accuracyPct.round(),
          'accuracy_percent':
              accuracyPct.round(),
          'attempted_count':
              _attemptedCount,
          'correct_count':
              correctCount,
          'wrong_count':
              wrongCount,
          'total_questions':
              widget.questions.length,
          'weak_subject':
              determinedWeak,
          'strong_subject':
              determinedStrong,
          'detailed_responses':
              detailedResponses,
        };

        await client
            .from('batch_submissions')
            .insert(submissionData);

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                '✅ Mock Result Synced to Classroom Dashboard!',
              ),
              backgroundColor:
                  Color(0xFF16A34A),
              duration:
                  Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        debugPrint(
          "❌ [CBT_DEBUG] CRITICAL SUPABASE INSERT FAILED: $e",
        );

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(
            SnackBar(
              content: Text(
                '❌ DB Submission Failed: $e',
              ),
              backgroundColor: Colors.red,
              duration:
                  const Duration(seconds: 5),
            ),
          );
        }
      }
    }
    } finally {
      // Record pura ho ya beech me kuch atke — result par hi le jao, atko mat
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isExamSubmitted = true;
        });
      }
    }
  }

  // ============================================================
  // FORMAT TIME
  // ============================================================

  String _formatTime(int totalSec) {
    final int m = totalSec ~/ 60;
    final int s = totalSec % 60;

    return "${m.toString().padLeft(2, '0')}:"
        "${s.toString().padLeft(2, '0')}";
  }

  // ============================================================
  // BATCH CODE DIALOG
  // ============================================================

  void _openBatchCodeDialog(
    String coachingName,
  ) async {
    final prefs =
        await SharedPreferences.getInstance();

    final existingName =
        prefs.getString('user_name') ??
            prefs.getString(
                'custom_aspirant_name') ??
            '';

    final existingContact =
        prefs.getString('user_mobile') ??
            prefs.getString(
                'student_contact_id') ??
            '';

    final nameCtrl =
        TextEditingController(
      text: existingName,
    );

    final contactCtrl =
        TextEditingController(
      text: existingContact != 'N/A'
          ? existingContact
          : '',
    );

    final codeCtrl =
        TextEditingController();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.school_rounded,
                color:
                    Color(0xFF2563EB),
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'Join Classroom Batch',
                style: TextStyle(
                  fontWeight:
                      FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          content:
              SingleChildScrollView(
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter details shared by $coachingName:',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: nameCtrl,
                  textCapitalization:
                      TextCapitalization.words,
                  decoration:
                      const InputDecoration(
                    labelText:
                        'Student Full Name (e.g. Suresh Kumar)',
                    border:
                        OutlineInputBorder(),
                    isDense: true,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller:
                      contactCtrl,
                  decoration:
                      const InputDecoration(
                    labelText:
                        'Roll No. / Mobile No.',
                    border:
                        OutlineInputBorder(),
                    isDense: true,
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: codeCtrl,
                  textCapitalization:
                      TextCapitalization.characters,
                  decoration:
                      const InputDecoration(
                    hintText: 'e.g. 111',
                    labelText:
                        'Secret Batch Code',
                    border:
                        OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(ctx),
              child:
                  const Text('Cancel'),
            ),

            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF2563EB),
                foregroundColor:
                    Colors.white,
              ),
              onPressed: () async {
                final enteredName =
                    nameCtrl.text.trim();

                final enteredContact =
                    contactCtrl.text.trim();

                final enteredCode =
                    codeCtrl.text
                        .trim()
                        .toUpperCase();

                if (enteredName.isEmpty ||
                    enteredCode.isEmpty) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Name and Batch Code are required!',
                      ),
                    ),
                  );

                  return;
                }

                await prefs.setString(
                  'custom_aspirant_name',
                  enteredName,
                );

                await prefs.setString(
                  'user_name',
                  enteredName,
                );

                await prefs.setString(
                  'student_contact_id',
                  enteredContact.isNotEmpty
                      ? enteredContact
                      : 'N/A',
                );

                if (enteredContact.isNotEmpty) {
                  await prefs.setString(
                    'user_mobile',
                    enteredContact,
                  );
                }

                await prefs.setString(
                  'user_enrolled_batch_code',
                  enteredCode,
                );

                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }

                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(
                    SnackBar(
                      content: Text(
                        '🎉 Verified! Enrolled $enteredName with code $enteredCode',
                      ),
                      backgroundColor:
                          const Color(0xFF16A34A),
                    ),
                  );
                }
              },
              child:
                  const Text('Join Batch 🚀'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // PHONE
  // ============================================================

  void _callOrWhatsApp(
    String? phone,
  ) async {
    if (phone == null || phone.isEmpty) {
      return;
    }

    final clean =
        phone.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    final uri =
        Uri.parse('tel:$clean');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_preparingRules) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_isExamSubmitted) {
      return _buildResultReportScreen();
    }

    if (_isSubmitting) {
      return _buildSubmittingScreen();
    }

    final currentQ =
        widget.questions[_currentIndex];

    final String qText =
        currentQ.getText(_isHindi);

    final List<String> currentOptions =
        _optionsFor(currentQ);

    final List<String>? statements =
        _isHindi
            ? currentQ.sh
            : currentQ.se;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult:
          (didPop, result) async {
        if (didPop) {
          await _saveCurrentProgressImmediate();
        }
      },
      child: Scaffold(
        backgroundColor:
            Colors.white,

        appBar: AppBar(
          backgroundColor:
              const Color(0xFF1E293B),
          foregroundColor:
              Colors.white,
          iconTheme: const IconThemeData(
            color: Colors.white,
          ),
          title: Text(
            widget.testTitle,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          actions: [
            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              margin:
                  const EdgeInsets.symmetric(
                vertical: 10,
              ),
              decoration:
                  BoxDecoration(
                color:
                    const Color(0xFFFFF5F5),
                borderRadius:
                    BorderRadius.circular(6),
              ),
              child: ValueListenableBuilder<int>(
                valueListenable: _timeLeft,
                builder: (context, seconds, _) {
                  return Text(
                    _formatTime(seconds),
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(width: 8),

            TextButton(
              onPressed: () {
                setState(() {
                  _isHindi = !_isHindi;
                });
              },
              child: Text(
                _isHindi
                    ? "EN 🇬🇧"
                    : "HI 🇮🇳",
                style:
                    const TextStyle(
                  color: Colors.white,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ),

            IconButton(
              icon: const Icon(
                Icons.grid_view_rounded,
                color: Colors.white,
              ),
              tooltip:
                  "Question Palette",
              onPressed: () =>
                  showModalBottomSheet(
                context: context,
                isScrollControlled:
                    true,
                shape:
                    const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(
                    top:
                        Radius.circular(20),
                  ),
                ),
                builder: (ctx) {
                  return CbtPaletteDrawer(
                    totalQuestions:
                        widget.questions.length,
                    currentIndex:
                        _currentIndex,
                    userAnswers:
                        _userAnswers,
                    explicitSkipIndex: _rules.explicitSkip ? 4 : null,
                    markedForReview:
                        _markedForReview,
                    onSelectQuestion:
                        (idx) {
                      setState(() {
                        _currentIndex =
                            idx;
                      });

                      _checkBookmarkStatus();
                      _saveCurrentProgressImmediate();
                    },
                  );
                },
              ),
            ),
          ],
        ),

        body: Column(
          children: [
            // ====================================================
            // QUESTION HEADER
            // ====================================================

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              color:
                  const Color(0xFFF8FAFC),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,
                children: [
                  Text(
                    "QUESTION "
                    "${_currentIndex + 1} "
                    "OF "
                    "${widget.questions.length}",
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  IconButton(
                    icon: Icon(
                      _isBookmarked
                          ? Icons.bookmark
                          : Icons
                              .bookmark_outline,
                      color: _isBookmarked
                          ? const Color(
                              0xFF2563EB)
                          : Colors.grey,
                    ),
                    onPressed:
                        _toggleBookmarkQuestion,
                    tooltip:
                        "Bookmark Question",
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // ====================================================
            // QUESTION BODY
            // ====================================================

            Expanded(
              child:
                  SingleChildScrollView(
                padding:
                    const EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    LatexText(
                      "Q${_currentIndex + 1}. $qText",
                      style:
                          const TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Colors.black87,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(
                        height: 12),

                    if (statements != null &&
                        statements.isNotEmpty) ...[
                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: statements
                            .asMap()
                            .entries
                            .map(
                          (entry) {
                            final int index =
                                entry.key + 1;

                            final String
                                stmtText =
                                entry.value
                                    .trim()
                                    .replaceFirst(
                                      RegExp(
                                        r'^(\(\d+\)|\d+\.)\s*',
                                      ),
                                      '',
                                    );

                            return Container(
                              width:
                                  double.infinity,
                              margin:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 4,
                              ),
                              padding:
                                  const EdgeInsets
                                      .all(10),
                              decoration:
                                  BoxDecoration(
                                color:
                                    const Color(
                                        0xFFF1F5F9),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  8,
                                ),
                                border:
                                    const Border(
                                  left:
                                      BorderSide(
                                    color:
                                        Color(
                                            0xFF2575FC),
                                    width: 4,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration:
                                        BoxDecoration(
                                      color:
                                          const Color(
                                              0xFF2575FC),
                                      borderRadius:
                                          BorderRadius
                                              .circular(
                                        4,
                                      ),
                                    ),
                                    child: Text(
                                      "($index)",
                                      style:
                                          const TextStyle(
                                        color:
                                            Colors.white,
                                        fontSize:
                                            11,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(
                                      width: 8),

                                  Expanded(
                                    child:
                                        LatexText(
                                      stmtText,
                                      style:
                                          const TextStyle(
                                        fontSize:
                                            13.5,
                                        color:
                                            Color(
                                                0xFF1E293B),
                                        height:
                                            1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ).toList(),
                      ),

                      const SizedBox(
                          height: 12),
                    ],

                    // ==================================================
                    // OPTIONS
                    // ==================================================
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${_rules.label}: +${_rules.correctMarks} / −${_rules.wrongPenalty == 1 / 3 ? '1/3' : _rules.wrongPenalty}${_rules.provisional ? ' • reference only' : ''}\n$_rulesSource',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    if (_rules.explicitSkip)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Skip ke liye E chunein. Blank penalty: ${_rules.blankPenaltyOverride ?? _rules.wrongPenalty}.',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ...List.generate(
                      currentOptions.length,
                      (optIdx) {
                        final bool
                            isSelected =
                            _userAnswers[
                                    _currentIndex] ==
                                optIdx;

                        return Container(
                          margin:
                              const EdgeInsets
                                  .symmetric(
                            vertical: 6,
                          ),
                          child: InkWell(
                            onTap: () =>
                                _selectOption(
                              optIdx,
                            ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              10,
                            ),
                            child: Container(
                              padding:
                                  const EdgeInsets
                                      .all(12),
                              decoration:
                                  BoxDecoration(
                                color: isSelected
                                    ? const Color(
                                        0xFFEFF6FF)
                                    : Colors.white,
                                border:
                                    Border.all(
                                  color: isSelected
                                      ? const Color(
                                          0xFF2575FC)
                                      : const Color(
                                          0xFFE2E8F0),
                                  width:
                                      isSelected
                                          ? 2
                                          : 1,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  10,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor:
                                        isSelected
                                            ? const Color(
                                                0xFF2575FC)
                                            : Colors
                                                .grey
                                                .shade200,
                                    child: Text(
                                      String.fromCharCode(
                                        65 +
                                            optIdx,
                                      ),
                                      style:
                                          TextStyle(
                                        fontSize:
                                            11,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                        color: isSelected
                                            ? Colors
                                                .white
                                            : Colors
                                                .black87,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(
                                      width: 12),

                                  Expanded(
                                    child:
                                        LatexText(
                                      currentOptions[
                                          optIdx],
                                      style:
                                          TextStyle(
                                        fontSize:
                                            13.5,
                                        color:
                                            Colors
                                                .black87,
                                        fontWeight:
                                            isSelected
                                                ? FontWeight
                                                    .bold
                                                : FontWeight
                                                    .normal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // ==========================================================
            // BOTTOM NAVIGATION
            // ==========================================================

            SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  14,
                ),
                decoration:
                    const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(
                      color:
                          Color(0xFFE2E8F0),
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Color(0x12000000),
                      blurRadius: 8,
                      offset:
                          Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    // ================================================
                    // CLEAR + REVIEW
                    // ================================================

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .spaceBetween,
                      children: [
                        TextButton.icon(
                          style:
                              TextButton.styleFrom(
                            foregroundColor:
                                _userAnswers[
                                            _currentIndex] !=
                                        null
                                    ? Colors
                                        .red
                                        .shade600
                                    : Colors
                                        .grey
                                        .shade400,
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            visualDensity:
                                VisualDensity
                                    .compact,
                          ),
                          icon:
                              const Icon(
                            Icons
                                .clear_all_rounded,
                            size: 16,
                          ),
                          label:
                              const Text(
                            "Clear Response",
                            style:
                                TextStyle(
                              fontSize:
                                  11.5,
                              fontWeight:
                                  FontWeight
                                      .w600,
                            ),
                          ),
                          onPressed:
                              _userAnswers[
                                          _currentIndex] !=
                                      null
                                  ? () {
                                      setState(
                                        () {
                                          _userAnswers
                                              .remove(
                                            _currentIndex,
                                          );
                                        },
                                      );

                                      _saveCurrentProgressImmediate();
                                    }
                                  : null,
                        ),

                        TextButton.icon(
                          style:
                              TextButton.styleFrom(
                            foregroundColor:
                                _markedForReview
                                        .contains(
                                            _currentIndex)
                                    ? const Color(
                                        0xFF8E44AD)
                                    : Colors
                                        .grey
                                        .shade600,
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            visualDensity:
                                VisualDensity
                                    .compact,
                          ),
                          icon: Icon(
                            _markedForReview
                                    .contains(
                                        _currentIndex)
                                ? Icons
                                    .bookmark_rounded
                                : Icons
                                    .bookmark_outline_rounded,
                            size: 16,
                          ),
                          label: Text(
                            _markedForReview
                                    .contains(
                                        _currentIndex)
                                ? "Marked"
                                : "Review Later",
                            style:
                                const TextStyle(
                              fontSize:
                                  11.5,
                              fontWeight:
                                  FontWeight
                                      .w600,
                            ),
                          ),
                          onPressed:
                              _toggleReview,
                        ),
                      ],
                    ),

                    const SizedBox(
                        height: 8),

                    // ================================================
                    // PREV / SUBMIT / NEXT
                    // ================================================

                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child:
                              OutlinedButton(
                            style:
                                OutlinedButton
                                    .styleFrom(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 12,
                              ),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  9,
                                ),
                              ),
                              side:
                                  const BorderSide(
                                color:
                                    Color(
                                        0xFFCBD5E1),
                              ),
                            ),
                            onPressed:
                                _currentIndex >
                                        0
                                    ? () {
                                        setState(
                                          () {
                                            _currentIndex--;
                                          },
                                        );

                                        _checkBookmarkStatus();
                                        _saveCurrentProgressImmediate();
                                      }
                                    : null,
                            child:
                                const Text(
                              "← PREV",
                              style:
                                  TextStyle(
                                fontSize:
                                    12,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(
                            width: 8),

                        Expanded(
                          flex: 3,
                          child:
                              ElevatedButton(
                            style:
                                ElevatedButton
                                    .styleFrom(
                              backgroundColor:
                                  const Color(
                                      0xFF16A34A),
                              foregroundColor:
                                  Colors.white,
                              elevation: 0,
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 12,
                              ),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  9,
                                ),
                              ),
                            ),
                            onPressed: _showSubmitConfirmDialog,
                            child:
                                const Text(
                              "SUBMIT",
                              style:
                                  TextStyle(
                                fontSize:
                                    12,
                                fontWeight:
                                    FontWeight
                                        .w900,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(
                            width: 8),

                        Expanded(
                          flex: 3,
                          child:
                              ElevatedButton(
                            style:
                                ElevatedButton
                                    .styleFrom(
                              backgroundColor:
                                  const Color(
                                      0xFF2563EB),
                              foregroundColor:
                                  Colors.white,
                              elevation: 0,
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 12,
                              ),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  9,
                                ),
                              ),
                            ),
                            onPressed: () {
                              if (_currentIndex <
                                  widget.questions
                                          .length -
                                      1) {
                                setState(
                                  () {
                                    _currentIndex++;
                                  },
                                );

                                _checkBookmarkStatus();
                                _saveCurrentProgressImmediate();
                              } else {
                                _showSubmitConfirmDialog();
                              }
                            },
                            child: Text(
                              _currentIndex <
                                      widget.questions
                                              .length -
                                          1
                                  ? "SAVE & NEXT →"
                                  : "FINISH",
                              style:
                                  const TextStyle(
                                fontSize:
                                    12,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // RESULT REPORT
  // ============================================================

  // Submit ke baad, record hone tak ki intezaar screen — peeche jaana band,
  // taaki aadha record karke student nikal na jaye
  Widget _buildSubmittingScreen() {
    return const PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: Color(0xFF2563EB),
                ),
                SizedBox(height: 18),
                Text(
                  'Result taiyaar ho raha hai...',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Har sawal record ho raha hai (stats, Wrong Vault, AI analysis). Ek pal ruko.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultReportScreen() {
    final int total =
        widget.questions.length;

    int correct = 0;
    int wrong = 0;

    _userAnswers.forEach(
      (qIdx, userAns) {
        if (qIdx >= 0 &&
            qIdx < widget.questions.length) {
          if (_isExplicitSkip(userAns)) return;
          if (userAns ==
              widget.questions[qIdx]
                  .answerIndex) {
            correct++;
          } else {
            wrong++;
          }
        }
      },
    );

    final int attempted = _attemptedCount;
    final int skipped = total - attempted;
    final double score = _rules.score(correct, wrong, _blankCount);

    final coachingName =
        _coachingInfo?['name'] ??
            'Classroom Academy';

    final district =
        _coachingInfo?['district'] ??
            _coachingInfo?['city'] ??
            'Bihar';

    final helpline =
        _coachingInfo?['contact_number'];

    final ownerHandle =
        _coachingInfo?['owner_name'] ??
            widget.creatorHandle;

    // ============================================================
    // IMPORTANT:
    // ONLY ATTEMPTED QUESTION INDEXES
    // ============================================================

    final List<int>
        attemptedQuestionIndexes =
        _userAnswers.keys
            .where(
              (index) =>
                  index >= 0 &&
                  index < widget.questions.length &&
                  !_isExplicitSkip(_userAnswers[index]),
            )
            .toList()
          ..sort();

    return Scaffold(
      appBar: AppBar(
        title:
            const Text(
          "Performance Summary",
        ),
      ),

      body:
          SingleChildScrollView(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              '🏆',
              style:
                  TextStyle(fontSize: 48),
            ),

            const SizedBox(height: 8),

            Text(
              'Raw score • ${_rules.label}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(_rulesSource, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
            if (_rules.provisional)
              const Text('Practice reference only; verify the applicable notification.', textAlign: TextAlign.center),
            const SizedBox(height: 16),

            CbtPieChartCard(
              correct: correct,
              wrong: wrong,
              skipped: skipped,
            ),

            const SizedBox(height: 16),

            // ==================================================
            // SUMMARY CARD
            // ==================================================

            Card(
              child: Padding(
                padding:
                    const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _scoreRow(
                      "Total Questions",
                      "$total",
                    ),

                    _scoreRow(
                      "Attempted",
                      "$attempted",
                    ),

                    _scoreRow(
                      "Correct Answers",
                      "$correct",
                      color:
                          Colors.green,
                    ),

                    _scoreRow(
                      "Wrong Answers",
                      "$wrong",
                      color:
                          Colors.red,
                    ),

                    _scoreRow(
                      "Skipped",
                      "$skipped",
                    ),

                    if (wrong > 0) ...[
                      const SizedBox(
                          height: 10),

                      Container(
                        padding:
                            const EdgeInsets
                                .all(10),
                        decoration:
                            BoxDecoration(
                          color:
                              const Color(
                                  0xFFEFF6FF),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            8,
                          ),
                          border:
                              Border.all(
                            color:
                                const Color(
                                    0xFFBFDBFE),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              "🎯",
                              style:
                                  TextStyle(
                                fontSize:
                                    16,
                              ),
                            ),
                            SizedBox(
                                width: 8),
                            Expanded(
                              child: Text(
                                "Galat questions Vault me save ho gaye hain! Deep AI Trap Analysis ke liye Profile ➔ Wrong Question Vault dekhein.",
                                style:
                                    TextStyle(
                                  fontSize:
                                      11.5,
                                  color:
                                      Color(
                                          0xFF1E40AF),
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  height:
                                      1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Divider(
                      height: 20,
                    ),

                    if (_rules.explicitSkip)
                      _scoreRow("E selected (no penalty)", "$_explicitSkipCount"),
                    _scoreRow("Blank penalty", "$_blankCount × $_blankPenalty"),

                    _scoreRow(
                      "Your Final Score",
                      score.toStringAsFixed(
                        2,
                      ),
                      color:
                          const Color(
                              0xFF2575FC),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),

            // ==================================================
            // COACHING CARD
            // ==================================================

            if (!widget.isBatchTest &&
                _coachingInfo != null) ...[
              const SizedBox(
                  height: 16),

              Container(
                width:
                    double.infinity,
                padding:
                    const EdgeInsets.all(
                  16,
                ),
                decoration:
                    BoxDecoration(
                  gradient:
                      const LinearGradient(
                    colors: [
                      Color(0xFFEFF6FF),
                      Colors.white,
                    ],
                    begin:
                        Alignment.topLeft,
                    end: Alignment
                        .bottomRight,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    16,
                  ),
                  border:
                      Border.all(
                    color:
                        const Color(
                                0xFF2563EB)
                            .withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration:
                              BoxDecoration(
                            color:
                                const Color(
                                    0xFF2563EB),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              6,
                            ),
                          ),
                          child:
                              const Text(
                            'OFFICIAL CLASSROOM BATCH',
                            style:
                                TextStyle(
                              color:
                                  Colors.white,
                              fontSize:
                                  9.5,
                              fontWeight:
                                  FontWeight
                                      .w900,
                            ),
                          ),
                        ),

                        const Spacer(),

                        if (ownerHandle !=
                            null)
                          InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) =>
                                          CreatorProfileScreen(
                                    creatorHandle:
                                        ownerHandle,
                                    isDarkMode:
                                        Theme.of(
                                      context,
                                    ).brightness ==
                                            Brightness
                                                .dark,
                                  ),
                                ),
                              );
                            },
                            child:
                                const Text(
                              'View Center →',
                              style:
                                  TextStyle(
                                color:
                                    Color(
                                        0xFF2563EB),
                                fontSize:
                                    11.5,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(
                        height: 8),

                    const Text(
                      'Liked this Mock Drill? 🚀',
                      style:
                          TextStyle(
                        fontSize:
                            15.5,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),

                    const SizedBox(
                        height: 3),

                    Text(
                      'Enroll in $coachingName ($district) classroom batch for 20+ Full CBT Tests, Rank Analysis & Complete Handouts.',
                      style:
                          TextStyle(
                        fontSize:
                            12,
                        color: Colors
                            .grey
                            .shade700,
                        height:
                            1.35,
                      ),
                    ),

                    const SizedBox(
                        height: 12),

                    Row(
                      children: [
                        Expanded(
                          child:
                              ElevatedButton
                                  .icon(
                            icon:
                                const Icon(
                              Icons
                                  .vpn_key_rounded,
                              size: 14,
                            ),
                            label:
                                const Text(
                              'Have Code? Unlock',
                              style:
                                  TextStyle(
                                fontSize:
                                    12,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                            style:
                                ElevatedButton
                                    .styleFrom(
                              backgroundColor:
                                  const Color(
                                      0xFF16A34A),
                              foregroundColor:
                                  Colors
                                      .white,
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  8,
                                ),
                              ),
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical:
                                    10,
                              ),
                            ),
                            onPressed: () =>
                                _openBatchCodeDialog(
                              coachingName,
                            ),
                          ),
                        ),

                        if (helpline !=
                                null &&
                            helpline
                                .isNotEmpty) ...[
                          const SizedBox(
                              width: 8),

                          Expanded(
                            child:
                                OutlinedButton
                                    .icon(
                              icon:
                                  const Icon(
                                Icons
                                    .phone_in_talk_rounded,
                                size: 14,
                              ),
                              label:
                                  const Text(
                                'Contact Helpline',
                                style:
                                    TextStyle(
                                  fontSize:
                                      12,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                              style:
                                  OutlinedButton
                                      .styleFrom(
                                foregroundColor:
                                    const Color(
                                        0xFF2563EB),
                                side:
                                    const BorderSide(
                                  color:
                                      Color(
                                          0xFF2563EB),
                                ),
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    8,
                                  ),
                                ),
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical:
                                      10,
                                ),
                              ),
                              onPressed: () =>
                                  _callOrWhatsApp(
                                helpline,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(
                height: 20),

            // ==================================================
            // DETAILED REVIEW TITLE
            // ==================================================

            Align(
              alignment:
                  Alignment.centerLeft,
              child: Text(
                attempted > 0
                    ? "Detailed Review — $attempted Attempted Questions"
                    : "Detailed Review",
                style:
                    const TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(
                height: 10),

            // ==================================================
            // NO ATTEMPT
            // ==================================================

            if (attempted == 0)
              Container(
                width:
                    double.infinity,
                padding:
                    const EdgeInsets.all(
                  20,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      const Color(
                          0xFFF8FAFC),
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                  border:
                      Border.all(
                    color:
                        const Color(
                            0xFFE2E8F0),
                  ),
                ),
                child: const Column(
                  children: [
                    Text(
                      "📝",
                      style:
                          TextStyle(
                        fontSize: 36,
                      ),
                    ),

                    SizedBox(height: 8),

                    Text(
                      "No Questions Attempted",
                      style:
                          TextStyle(
                        fontSize: 14,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),

                    SizedBox(height: 4),

                    Text(
                      "Aapne is mock test mein koi question attempt nahi kiya.",
                      textAlign:
                          TextAlign.center,
                      style:
                          TextStyle(
                        fontSize: 12,
                        color:
                            Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

            // ==================================================
            // ONLY ATTEMPTED QUESTIONS
            // ==================================================

            ...attemptedQuestionIndexes
                .map(
              (i) {
                final q =
                    widget.questions[i];

                final userAns =
                    _userAnswers[i];

                final bool isCorrect =
                    userAns ==
                        q.answerIndex;

                final int timeSpent =
                    _questionTimers[i] ??
                        0;

                final List<String>
                    options =
                    q.getOptions(
                        _isHindi);

                return Card(
                  margin:
                      const EdgeInsets
                          .symmetric(
                    vertical: 8,
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets
                            .all(14),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        // ======================================
                        // STATUS
                        // ======================================

                        Row(
                          children: [
                            Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration:
                                  BoxDecoration(
                                color: isCorrect
                                    ? const Color(
                                        0xFFDCFCE7)
                                    : const Color(
                                        0xFFFEE2E2),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  6,
                                ),
                              ),
                              child:
                                  Text(
                                "Q${i + 1}",
                                style:
                                    TextStyle(
                                  fontSize:
                                      11,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  color: isCorrect
                                      ? const Color(
                                          0xFF15803D)
                                      : const Color(
                                          0xFFDC2626),
                                ),
                              ),
                            ),

                            const SizedBox(
                                width: 8),

                            Text(
                              isCorrect
                                  ? "CORRECT"
                                  : "WRONG",
                              style:
                                  TextStyle(
                                fontSize:
                                    11,
                                fontWeight:
                                    FontWeight
                                        .w900,
                                color: isCorrect
                                    ? Colors
                                        .green
                                    : Colors
                                        .red,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(
                            height: 8),

                        // ======================================
                        // QUESTION
                        // ======================================

                        LatexText(
                          "Q${i + 1}. ${q.getText(_isHindi)}",
                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight
                                    .bold,
                            color:
                                Colors.black87,
                            fontSize:
                                14,
                            height:
                                1.4,
                          ),
                        ),

                        const SizedBox(
                            height: 8),

                        // ======================================
                        // USER ANSWER
                        // ======================================

                        Text(
                          "Your Answer: ${options[userAns!]}",
                          style:
                              TextStyle(
                            color: isCorrect
                                ? Colors
                                    .green
                                : Colors
                                    .red,
                            fontWeight:
                                FontWeight
                                    .bold,
                            fontSize:
                                13,
                          ),
                        ),

                        // ======================================
                        // CORRECT ANSWER
                        // ======================================

                        Text(
                          "Correct Answer: ${options[q.answerIndex]}",
                          style:
                              const TextStyle(
                            color:
                                Colors.green,
                            fontWeight:
                                FontWeight
                                    .bold,
                            fontSize:
                                13,
                          ),
                        ),

                        const SizedBox(
                            height: 4),

                        // ======================================
                        // TIME
                        // ======================================

                        Text(
                          "⏱️ Time Spent: ${timeSpent}s",
                          style:
                              const TextStyle(
                            fontSize:
                                11,
                            color:
                                Colors.grey,
                          ),
                        ),

                        const SizedBox(
                            height: 8),

                        // ======================================
                        // EXPLANATION
                        // ======================================

                        Container(
                          width:
                              double.infinity,
                          padding:
                              const EdgeInsets
                                  .all(10),
                          decoration:
                              BoxDecoration(
                            color: Colors
                                .grey
                                .shade100,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              6,
                            ),
                          ),
                          child:
                              Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              LatexText(
                                "Explanation: ${q.explanation.isNotEmpty ? q.explanation : 'N/A'}",
                                style:
                                    const TextStyle(
                                  fontSize:
                                      12,
                                  color:
                                      Colors.black87,
                                ),
                              ),

                              // ==================================
                              // WRONG QUESTION NOTICE
                              // ==================================

                              if (!isCorrect) ...[
                                const SizedBox(
                                    height: 10),

                                Container(
                                  padding:
                                      const EdgeInsets
                                          .all(8),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        const Color(
                                            0xFFEFF6FF),
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      6,
                                    ),
                                    border:
                                        Border.all(
                                      color:
                                          const Color(
                                              0xFFBFDBFE),
                                    ),
                                  ),
                                  child:
                                      const Row(
                                    children: [
                                      Text(
                                        "💡",
                                        style:
                                            TextStyle(
                                          fontSize:
                                              14,
                                        ),
                                      ),
                                      SizedBox(
                                          width:
                                              8),
                                      Expanded(
                                        child:
                                            Text(
                                          "AI Analysis ke liye apne Profile ke 'Wrong Question Vault' par jayein.",
                                          style:
                                              TextStyle(
                                            fontSize:
                                                11.5,
                                            color:
                                                Color(
                                                    0xFF1E40AF),
                                            fontWeight:
                                                FontWeight
                                                    .bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(
                                  height: 10),

                              // ==================================
                              // WIKI CONTRIBUTION
                              // ==================================

                              WikiContributionBox(
                                subFolder:
                                    widget
                                        .subFolder,
                                qIndex: i,
                                questionSnippet:
                                    q.getText(
                                  _isHindi,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SCORE ROW
  // ============================================================

  Widget _scoreRow(
    String label,
    String value, {
    Color? color,
    bool isBold = false,
  }) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 4,
      ),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment
                .spaceBetween,
        children: [
          Text(
            label,
            style:
                const TextStyle(
              fontSize: 13,
            ),
          ),

          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold
                  ? FontWeight.bold
                  : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}