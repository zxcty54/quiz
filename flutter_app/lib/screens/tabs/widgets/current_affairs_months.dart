/// Generates the generator's English filename format for every calendar month.
/// The archive starts in June 2026, the earliest month previously offered.
class MonthAffairConfig {
  final String label;
  final String fileName;

  const MonthAffairConfig({required this.label, required this.fileName});
}

List<MonthAffairConfig> currentAffairsMonths(DateTime now) {
  const names = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  // Match the generator's IST calendar, regardless of the device timezone.
  final ist = now.toUtc().add(const Duration(hours: 5, minutes: 30));
  final current = ist.year * 12 + ist.month - 1;
  const first = 2026 * 12 + 5; // June 2026
  final last = current < first ? first : current;
  return List.generate(last - first + 1, (index) {
    final number = last - index;
    final year = number ~/ 12;
    final name = names[number % 12];
    return MonthAffairConfig(
      label: '$name $year',
      fileName: '${name.toLowerCase()}_$year.json',
    );
  });
}
