import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/mock_exam_rules.dart';

/// A completely validated JSON document. Invalid documents are never applied.
class MockRulesConfig {
  final String revision;
  final Map<String, MockExamRules> profiles;
  final Map<String, String> routes;
  final List<String> fullPaths;
  MockRulesConfig(this.revision, this.profiles, this.routes, this.fullPaths);

  static double _amount(dynamic value, {required bool positive}) {
    double n;
    if (value is num) {
      n = value.toDouble();
    } else if (value is Map && value['numerator'] is int && value['denominator'] is int && value['denominator'] > 0) {
      n = (value['numerator'] as int) / (value['denominator'] as int);
    } else {
      throw const FormatException('Invalid marks');
    }
    if (!n.isFinite || n < 0 || n > 100 || (positive && n == 0)) throw const FormatException('Marks out of range');
    return n;
  }

  static MockExamRules parseProfile(String id, dynamic raw) {
    if (raw is! Map || id.isEmpty || id.length > 80 || raw['label'] is! String ||
        (raw['label'] as String).trim().isEmpty || (raw['label'] as String).length > 120 ||
        raw['explicit_skip'] is! bool || raw['provisional'] is! bool ||
        raw['full_minutes'] is! int || raw['sectional_minutes'] is! int ||
        raw['full_minutes'] < 1 || raw['full_minutes'] > 360 ||
        raw['sectional_minutes'] < 1 || raw['sectional_minutes'] > 360) {
      throw const FormatException('Invalid profile');
    }
    final skipIndex = raw['skip_index'] ?? 4;
    final skipEn = raw['skip_label_en'] ?? 'Not Attempted';
    final skipHi = raw['skip_label_hi'] ?? 'प्रयास नहीं किया गया';
    if (skipIndex is! int || skipIndex < 1 || skipIndex > 25 ||
        skipEn is! String || skipEn.trim().isEmpty || skipEn.length > 120 ||
        skipHi is! String || skipHi.trim().isEmpty || skipHi.length > 120) {
      throw const FormatException('Invalid skip option');
    }
    return MockExamRules(id, raw['label'] as String,
        _amount(raw['correct'], positive: true), _amount(raw['wrong_penalty'], positive: false),
        raw['full_minutes'] as int,
        explicitSkip: raw['explicit_skip'] as bool, provisional: raw['provisional'] as bool,
        blankPenaltyOverride: _amount(raw['blank_penalty'], positive: false),
        sectionalMinutes: raw['sectional_minutes'] as int,
        skipIndex: skipIndex, skipLabelEn: skipEn, skipLabelHi: skipHi);
  }

  factory MockRulesConfig.parse(dynamic data) {
    if (data is! Map || data['schema_version'] != 1 || data['revision'] is! String ||
        (data['revision'] as String).trim().isEmpty || (data['revision'] as String).length > 80 ||
        data['profiles'] is! Map || data['routes'] is! Map || data['full_paths'] is! List) {
      throw const FormatException('Invalid document');
    }
    final profiles = <String, MockExamRules>{};
    (data['profiles'] as Map).forEach((key, value) {
      if (key is! String) throw const FormatException('Invalid profile key');
      profiles[key] = parseProfile(key, value);
    });
    if (profiles.isEmpty || profiles.length > 100) throw const FormatException('Invalid profiles');
    final routes = <String, String>{};
    (data['routes'] as Map).forEach((key, value) {
      if (key is! String || !key.startsWith('sectional_mock/') || !key.endsWith('/') ||
          key != key.toLowerCase() || key.contains('..') || value is! String || !profiles.containsKey(value)) {
        throw const FormatException('Invalid route');
      }
      routes[key] = value;
    });
    if (routes.isEmpty || routes.length > 200) throw const FormatException('Invalid routes');
    final full = <String>[];
    for (final value in data['full_paths'] as List) {
      if (value is! String || !value.startsWith('sectional_mock/') || !value.endsWith('/') ||
          value != value.toLowerCase() || value.contains('..')) throw const FormatException('Invalid full path');
      full.add(value);
    }
    if (full.length > 200) throw const FormatException('Too many full paths');
    return MockRulesConfig(data['revision'] as String, profiles, routes, full);
  }

  MockExamRules? forPath(String path) {
    final clean = path.toLowerCase();
    String? best;
    for (final prefix in routes.keys) {
      if (clean.startsWith(prefix) && (best == null || prefix.length > best.length)) best = prefix;
    }
    return best == null ? null : profiles[routes[best]];
  }

  bool isFull(String path) => fullPaths.any((p) => path.toLowerCase().startsWith(p));
}

class LoadedMockRules {
  final MockRulesConfig? config;
  final String source;
  const LoadedMockRules(this.config, this.source);
}

class MockRulesService {
  static const _cacheKey = 'mock_exam_rules_valid_v1';
  static const _proxy = 'https://content-proxy.nitesh-skyhigh.workers.dev/mock_exam_rules.json';
  static const _raw = 'https://raw.githubusercontent.com/zxcty54/content_base/main/mock_exam_rules.json';
  static const _appKey = 'mt_4bd7ba22c736af380d9d3905';

  static Map<String, dynamic> snapshot(MockExamRules r) => {
    'id': r.id, 'label': r.label, 'correct': r.correctMarks, 'wrong_penalty': r.wrongPenalty,
    'blank_penalty': r.blankPenaltyOverride ?? (r.explicitSkip ? r.wrongPenalty : 0),
    'explicit_skip': r.explicitSkip, 'provisional': r.provisional,
    'skip_index': r.skipIndex, 'skip_label_en': r.skipLabelEn, 'skip_label_hi': r.skipLabelHi,
    'full_minutes': r.fullMinutes, 'sectional_minutes': r.sectionalMinutes,
  };

  static MockExamRules? fromSnapshot(dynamic raw) {
    try {
      if (raw is! Map || raw['id'] is! String) return null;
      return MockRulesConfig.parseProfile(raw['id'] as String, raw);
    } catch (_) { return null; }
  }

  static Future<LoadedMockRules> load({http.Client? client}) async {
    final ownClient = client == null;
    final activeClient = client ?? http.Client();
    try {
      // Cache-busting is intentional: updated rules should apply to the next new test.
      final ts = DateTime.now().millisecondsSinceEpoch;
      for (final url in ['$_raw?t=$ts', '$_proxy?t=$ts']) {
        try {
          final headers = <String, String>{'Cache-Control': 'no-cache'};
          if (url.startsWith(_proxy)) headers['X-App-Key'] = _appKey;
          final response = await activeClient.get(Uri.parse(url), headers: headers).timeout(const Duration(seconds: 4));
          if (response.statusCode != 200 || response.bodyBytes.length > 200000) continue;
          final text = utf8.decode(response.bodyBytes).replaceFirst(RegExp(r'^\uFEFF'), '');
          final config = MockRulesConfig.parse(jsonDecode(text));
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cacheKey, text);
          return LoadedMockRules(config, 'Online ${url.startsWith(_proxy) ? "proxy" : "GitHub"} • ${config.revision}');
        } catch (_) { /* Try the next source. */ }
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        final cached = prefs.getString(_cacheKey);
        if (cached != null) {
          final config = MockRulesConfig.parse(jsonDecode(cached));
          return LoadedMockRules(config, 'Cached • ${config.revision} (may be outdated)');
        }
      } catch (_) { /* Use bundled rules. */ }
      return const LoadedMockRules(null, 'Built-in rules (offline / config unavailable)');
    } finally {
      if (ownClient) activeClient.close();
    }
  }
}
