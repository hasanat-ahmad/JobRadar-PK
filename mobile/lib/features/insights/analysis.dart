import '../jobs/domain/jobs.dart';

List<String> skillsOf(RowData row) => (row['skills'] as List? ?? const [])
    .whereType<String>()
    .where((s) => s.trim().isNotEmpty)
    .toSet()
    .toList();

class SkillMatch {
  final List<String> found, missing;
  int? get percent => found.isEmpty && missing.isEmpty
      ? null
      : (found.length * 100 / (found.length + missing.length)).round();
  SkillMatch._(this.found, this.missing);
  factory SkillMatch(RowData job, String resume) {
    final found = <String>[], missing = <String>[];
    final text = resume.replaceAll(RegExp(r'\s+'), ' ');
    for (final skill in skillsOf(job)) {
      final pattern = RegExp(
        r'(?<![\w])' + RegExp.escape(skill) + r'(?![\w])',
        caseSensitive: false,
      );
      (pattern.hasMatch(text) ? found : missing).add(skill);
    }
    return SkillMatch._(List.unmodifiable(found), List.unmodifiable(missing));
  }
}

List<MapEntry<String, int>> topValues(List<RowData> rows, String key) {
  final counts = <String, int>{};
  for (final row in rows) {
    final items = key == 'skills'
        ? skillsOf(row)
        : [if (row[key] is String) row[key] as String];
    for (final item in items) {
      if (item.trim().isNotEmpty) {
        counts.update(item, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }
  final sorted = counts.entries.toList()
    ..sort(
      (a, b) => a.value == b.value
          ? a.key.compareTo(b.key)
          : b.value.compareTo(a.value),
    );
  return sorted.take(8).toList();
}
