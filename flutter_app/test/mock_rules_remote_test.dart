import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/services/mock_rules_service.dart';

void main() {
  late Map<String, dynamic> data;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    data = jsonDecode(File('../mock_exam_rules.json').readAsStringSync()) as Map<String, dynamic>;
  });

  test('configuration selects longest route and full/sectional timer', () {
    final config = MockRulesConfig.parse(data);
    final path = 'sectional_mock/bpsc/aedo/prelims/set1.json';
    final rule = config.forPath(path)!;
    expect(rule.id, 'aedo');
    expect(rule.score(10, 2, 1), closeTo(9, 1e-10));
    expect(config.isFull(path), isTrue);
    expect(rule.fullMinutes, 120);
    expect(rule.sectionalMinutes, 25);
    expect(config.isFull('sectional_mock/rrb/ntpc/mathematics/set1.json'), isFalse);
    expect(config.forPath('sectional_mock/rrb/ntpc/full/set1.json')!.id, 'rrb');
  });

  test('invalid partial or unsupported schema is rejected', () {
    (data['profiles'] as Map)['si']['wrong_penalty'] = -1;
    expect(() => MockRulesConfig.parse(data), throwsFormatException);
    data['schema_version'] = 999;
    expect(() => MockRulesConfig.parse(data), throwsFormatException);
  });

  test('valid online version is cached, invalid version falls back to cache', () async {
    final online = MockClient((_) async => http.Response.bytes(utf8.encode(jsonEncode(data)), 200));
    final a = await MockRulesService.load(client: online);
    expect(a.source, startsWith('Online'));
    expect(a.config!.forPath('sectional_mock/bihar_si/full/set1.json')!.wrongPenalty, .2);
    final invalid = MockClient((_) async => http.Response('{"schema_version":1}', 200));
    final b = await MockRulesService.load(client: invalid);
    expect(b.source, startsWith('Cached'));
    expect(b.config!.forPath('sectional_mock/bihar_si/full/set1.json')!.wrongPenalty, .2);
  });

  test('unavailable with no cache falls back to built-in', () async {
    final client = MockClient((_) async => http.Response('not found', 404));
    final loaded = await MockRulesService.load(client: client);
    expect(loaded.config, isNull);
    expect(loaded.source, contains('Built-in'));
  });


  test('JSON controls a new final skip option and added answer option', () {
    final profile = (data['profiles'] as Map)['bpsc'] as Map;
    profile['skip_index'] = 5;
    profile['skip_label_en'] = 'Do not answer';
    final rules = MockRulesConfig.parse(data).profiles['bpsc']!;
    final options = ['A', 'B', 'C', 'D', 'E'];
    expect(rules.supportsOptions(options, 4), isTrue);
    expect(rules.displayOptions(options, hindi: false, answerIndex: 4).last, 'Do not answer');
    expect(rules.skipLetter, 'F');
    expect(MockRulesService.fromSnapshot(MockRulesService.snapshot(rules))!.skipIndex, 5);
    expect(rules.supportsOptions(['A', 'B', 'C', 'D'], 0), isFalse);
  });
  test('snapshot retains rules after remote changes', () {
    final original = MockRulesConfig.parse(data).forPath('sectional_mock/bihar_si/full/set1.json')!;
    final snapshot = MockRulesService.snapshot(original);
    (data['profiles'] as Map)['si']['wrong_penalty'] = 0.8;
    final changed = MockRulesConfig.parse(data).forPath('sectional_mock/bihar_si/full/set1.json')!;
    final resumed = MockRulesService.fromSnapshot(snapshot)!;
    expect(changed.wrongPenalty, .8);
    expect(resumed.wrongPenalty, .2);
    expect(resumed.score(10, 2, 0), closeTo(19.6, 1e-10));
  });
}
