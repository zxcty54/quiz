import 'package:flutter_test/flutter_test.dart';
import '../lib/screens/tabs/widgets/current_affairs_months.dart';

void main() {
  test('year rollover follows IST and uses generator filename format', () {
    final december = currentAffairsMonths(DateTime.utc(2026, 12, 31, 18, 29));
    expect(december.first.fileName, 'december_2026.json');
    final january = currentAffairsMonths(DateTime.utc(2026, 12, 31, 18, 30));
    expect(january.first.label, 'January 2027');
    expect(january.first.fileName, 'january_2027.json');
    expect(january[1].fileName, 'december_2026.json');
    expect(january.last.fileName, 'june_2026.json');
  });

  test('later years do not need a hardcoded update', () {
    final months = currentAffairsMonths(DateTime.utc(2030, 3, 1));
    expect(months.first.fileName, 'march_2030.json');
    expect(months.last.fileName, 'june_2026.json');
  });
}
