import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/concept_widget_models.dart';

/// The bundled subject index plus the full subtopic files behind it, for both
/// concept widgets.
///
/// Same split and same delivery path the retired reality-check widget used:
/// the index
/// (`subjects.json`, ~135 KB each) ships inside the APK so the home teaser and
/// the hub render on a first launch with no network at all, while the opened
/// subtopic (~17 KB) is fetched from the public `zxcty54/content_base`
/// repository through the Cloudflare content proxy and then cached on the
/// device. Because the content is fetched rather than bundled, regenerating a
/// subtopic in the repository reaches installed apps without a new APK.
///
/// Progress is deliberately minimal: the only thing remembered is *which
/// subtopics have been opened*, so a chapter can show "4 / 26". Nothing here
/// scores an answer or stores a result, and the rapid-fire tally on the topic
/// screen lives in widget state and dies with the screen.
class ConceptWidgetService {
  ConceptWidgetService._();

  static const String contentRepo = 'zxcty54/content_base';
  static const String contentProxyBase =
      'https://content-proxy.nitesh-skyhigh.workers.dev';
  static const String contentAppKey = 'mt_4bd7ba22c736af380d9d3905';

  /// A subtopic file is roughly 17 KB, so it needs far less room than a Reality
  /// Truth pillar, but the proxy can still be slow on a cold cache.
  static const Duration fetchTimeout = Duration(seconds: 14);

  /// How long a downloaded subtopic is trusted before it is fetched again.
  static const int cacheDays = 7;

  /// The day the student first opened either concept widget. Shared by both so
  /// the two pace together, the way the retired reality-check widget anchored
  /// its own journey. Written once, on first read.
  static const String journeyStartKey = 'concept_widget_journey_start';

  /// How each widget walks the index: Trap to Truth takes every topic in order,
  /// Confusion Buster strides by five so the two cards never tease the same
  /// subtopic on the same day. Both strides are coprime with 206, so each walk
  /// visits every topic once before anything repeats.
  static int stepFor(ConceptWidgetKind kind) =>
      kind == ConceptWidgetKind.trapToTruth ? 1 : 5;

  static int offsetFor(ConceptWidgetKind kind) =>
      kind == ConceptWidgetKind.trapToTruth ? 0 : 3;

  /// Remembered language for both widgets, so the toggle set on one screen is
  /// still there on the next.
  static const String languageKey = 'concept_widget_language';

  static final Map<ConceptWidgetKind, ConceptIndex> _indexCache =
      <ConceptWidgetKind, ConceptIndex>{};
  static final Map<String, ConfusionBuster> _cbCache =
      <String, ConfusionBuster>{};
  static final Map<String, TrapToTruth> _tttCache = <String, TrapToTruth>{};

  /// The bundled index for one widget. Never throws; an unreadable asset yields
  /// an empty index and the screens render their empty state instead.
  static Future<ConceptIndex> loadIndex(ConceptWidgetKind kind) async {
    final cached = _indexCache[kind];
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.loadString(kind.indexAsset);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        debugPrint('Concept widgets: ${kind.indexAsset} is not a JSON object');
        final empty = ConceptIndex.empty(kind);
        _indexCache[kind] = empty;
        return empty;
      }
      final index = ConceptIndex.fromJson(
        kind,
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      _indexCache[kind] = index;
      return index;
    } catch (error) {
      debugPrint('Concept widgets: could not read ${kind.indexAsset} ($error)');
      final empty = ConceptIndex.empty(kind);
      _indexCache[kind] = empty;
      return empty;
    }
  }

  /// Mirrors tried in order, cheapest and most reliable first. `path` is the
  /// repository-relative file from the index, for example
  /// `confusion_busters/economy/inflation_and_prices/cpi_vs_wpi.json`.
  static List<String> mirrorsFor(String path) {
    final relative = path.startsWith('/') ? path.substring(1) : path;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return <String>[
      '$contentProxyBase/$relative',
      'https://raw.githack.com/$contentRepo/main/$relative',
      'https://cdn.statically.io/gh/$contentRepo/main/$relative',
      'https://fastly.jsdelivr.net/gh/$contentRepo@main/$relative?t=$stamp',
      'https://cdn.jsdelivr.net/gh/$contentRepo@main/$relative?t=$stamp',
      'https://raw.githubusercontent.com/$contentRepo/refs/heads/main/$relative',
    ];
  }

  static String _cacheKey(ConceptWidgetKind kind, String path) =>
      'concept_${kind.id}_${path.replaceAll('/', '_')}';

  /// One subtopic: memory cache, then the on-device cache, then the mirrors. A
  /// stale on-device copy still beats an empty screen.
  static Future<Map<String, dynamic>?> _fetchJson(
    ConceptWidgetKind kind,
    String path,
  ) async {
    final cacheKey = _cacheKey(kind, path);
    final stampKey = '${cacheKey}_at';
    String? stored;
    try {
      final prefs = await SharedPreferences.getInstance();
      stored = prefs.getString(cacheKey);
      final storedAt = prefs.getInt(stampKey) ?? 0;
      if (stored != null && storedAt > 0) {
        final age = DateTime.now()
            .difference(DateTime.fromMillisecondsSinceEpoch(storedAt))
            .inDays;
        if (age < cacheDays) {
          final cached = _decode(stored);
          if (cached != null) return cached;
        }
      }
    } catch (error) {
      debugPrint('Concept widgets: cache read failed for $path ($error)');
    }

    for (final url in mirrorsFor(path)) {
      try {
        final response = await http
            .get(
              Uri.parse(url),
              headers: <String, String>{
                'Cache-Control': 'no-cache',
                'X-App-Key': contentAppKey,
              },
            )
            .timeout(fetchTimeout);
        if (response.statusCode != 200) continue;

        final body = utf8
            .decode(response.bodyBytes)
            .trim()
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final decoded = _decode(body);
        if (decoded == null) continue;

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(cacheKey, body);
          await prefs.setInt(
            stampKey,
            DateTime.now().millisecondsSinceEpoch,
          );
        } catch (error) {
          debugPrint('Concept widgets: cache write failed for $path ($error)');
        }
        return decoded;
      } catch (error) {
        debugPrint('Concept widgets: $url failed ($error)');
      }
    }

    if (stored != null) {
      final stale = _decode(stored);
      if (stale != null) return stale;
    }
    return null;
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (error) {
      debugPrint('Concept widgets: unparsable body ($error)');
      return null;
    }
  }

  /// The full Confusion Buster for a subtopic, or null when it could not be
  /// reached. The screen shows a retry rather than a blank page.
  static Future<ConfusionBuster?> fetchConfusionBuster(
    ConceptSubtopic subtopic,
  ) async {
    final hit = _cbCache[subtopic.id];
    if (hit != null) return hit;

    final json = await _fetchJson(
      ConceptWidgetKind.confusionBuster,
      subtopic.file,
    );
    if (json == null) return null;
    final parsed = ConfusionBuster.fromJson(json);
    if (parsed.isEmpty) {
      debugPrint('Concept widgets: ${subtopic.file} parsed empty');
      return null;
    }
    _cbCache[subtopic.id] = parsed;
    return parsed;
  }

  /// The full Trap to Truth for a subtopic, or null when unreachable.
  static Future<TrapToTruth?> fetchTrapToTruth(ConceptSubtopic subtopic) async {
    final hit = _tttCache[subtopic.id];
    if (hit != null) return hit;

    final json = await _fetchJson(
      ConceptWidgetKind.trapToTruth,
      subtopic.file,
    );
    if (json == null) return null;
    final parsed = TrapToTruth.fromJson(json);
    if (parsed.isEmpty) {
      debugPrint('Concept widgets: ${subtopic.file} parsed empty');
      return null;
    }
    _tttCache[subtopic.id] = parsed;
    return parsed;
  }

  /// Drops the in-memory copies so a pull-to-refresh really re-reads. The
  /// on-device cache is left alone; it expires on its own after [cacheDays].
  static void clearMemoryCache() {
    _cbCache.clear();
    _tttCache.clear();
  }

  // ------------------------------------------------------------------
  // language
  // ------------------------------------------------------------------

  static Future<ConceptLanguage> language() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ConceptLanguage.fromCode(prefs.getString(languageKey));
    } catch (error) {
      debugPrint('Concept widgets: could not read the language ($error)');
      return ConceptLanguage.en;
    }
  }

  static Future<void> setLanguage(ConceptLanguage language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(languageKey, language.code);
    } catch (error) {
      debugPrint('Concept widgets: could not store the language ($error)');
    }
  }

  // ------------------------------------------------------------------
  // seen markers
  // ------------------------------------------------------------------

  static String _seenKey(ConceptWidgetKind kind) => 'concept_seen_${kind.id}';

  /// A mastered marker is the same *kind* of thing as the seen marker: one flag
  /// per subtopic, no score, no attempt history, no per-question record. It
  /// exists so finishing a topic leaves something behind that the next day's
  /// card can acknowledge.
  static String _masteredKey(ConceptWidgetKind kind) =>
      'concept_mastered_${kind.id}';

  /// Ids of the subtopics opened on this device. A marker, not a score: it only
  /// exists so a chapter can show how much is left.
  static Future<Set<String>> seenIds(ConceptWidgetKind kind) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_seenKey(kind)) ?? const <String>[])
          .toSet();
    } catch (error) {
      debugPrint('Concept widgets: could not read seen ids ($error)');
      return <String>{};
    }
  }

  static Future<void> markSeen(
    ConceptWidgetKind kind,
    String subtopicId,
  ) async {
    if (subtopicId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _seenKey(kind);
      final current = prefs.getStringList(key) ?? const <String>[];
      if (current.contains(subtopicId)) return;
      await prefs.setStringList(key, <String>[...current, subtopicId]);
    } catch (error) {
      debugPrint('Concept widgets: could not store a seen id ($error)');
    }
  }

  /// Ids of the subtopics finished end to end on this device.
  static Future<Set<String>> masteredIds(ConceptWidgetKind kind) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_masteredKey(kind)) ?? const <String>[])
          .toSet();
    } catch (error) {
      debugPrint('Concept widgets: could not read mastered ids ($error)');
      return <String>{};
    }
  }

  /// Flags a subtopic as mastered. Returns true when this call is the one that
  /// added it, so the screen can say "jud gaya" versus "pehle se tha".
  static Future<bool> markMastered(
    ConceptWidgetKind kind,
    String subtopicId,
  ) async {
    if (subtopicId.isEmpty) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _masteredKey(kind);
      final current = prefs.getStringList(key) ?? const <String>[];
      if (current.contains(subtopicId)) return false;
      await prefs.setStringList(key, <String>[...current, subtopicId]);
      return true;
    } catch (error) {
      debugPrint('Concept widgets: could not store a mastered id ($error)');
      return false;
    }
  }

  // ------------------------------------------------------------------
  // streak
  // ------------------------------------------------------------------

  /// How many distinct days the student has finished at least one topic.
  static const String streakDaysKey = 'concept_streak_days';

  /// The last day that counted, as milliseconds since epoch at local midnight.
  static const String streakLastKey = 'concept_streak_last';

  /// A streak that forgives: it grows by at most one per day and **never
  /// shrinks**. Miss a week and the number waits where it was instead of
  /// punishing the return - the point is to make showing up feel like
  /// something, not to make absence feel like a loss.
  static Future<int> streakDays() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(streakDaysKey) ?? 0;
    } catch (error) {
      debugPrint('Concept widgets: could not read the streak ($error)');
      return 0;
    }
  }

  /// Counts today towards the streak, once. Returns the streak after this
  /// call, so the celebration can quote it.
  static Future<int> registerStreakDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(streakLastKey);
      final days = prefs.getInt(streakDaysKey) ?? 0;
      if (last == today.millisecondsSinceEpoch) return days;
      await prefs.setInt(streakLastKey, today.millisecondsSinceEpoch);
      await prefs.setInt(streakDaysKey, days + 1);
      return days + 1;
    } catch (error) {
      debugPrint('Concept widgets: could not store the streak ($error)');
      return 0;
    }
  }

  // ------------------------------------------------------------------
  // day pacing
  // ------------------------------------------------------------------

  static Future<DateTime> _journeyStart() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getInt(journeyStartKey);
      if (stored != null) {
        final stamp = DateTime.fromMillisecondsSinceEpoch(stored);
        return DateTime(stamp.year, stamp.month, stamp.day);
      }
      await prefs.setInt(journeyStartKey, today.millisecondsSinceEpoch);
    } catch (error) {
      debugPrint('Concept widgets: journey start unavailable ($error)');
    }
    return today;
  }

  /// 1-based day of the student's concept journey. Day 1 is the day they first
  /// opened either widget, so every install gets its own full run through the
  /// pool instead of joining a global calendar mid-way.
  static Future<int> journeyDay() async {
    final start = await _journeyStart();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = today.difference(start).inDays + 1;
    return day < 1 ? 1 : day;
  }

  /// The day-pacing for one widget over the given index: what is open today,
  /// how much is unlocked, and which day each subtopic waits for.
  static Future<ConceptJourney> journey(
    ConceptWidgetKind kind,
    ConceptIndex index,
  ) async {
    final day = await journeyDay();
    return ConceptJourney(
      index: index,
      dayNumber: day,
      step: stepFor(kind),
      offset: offsetFor(kind),
    );
  }
}
