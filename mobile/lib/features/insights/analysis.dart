import '../jobs/domain/job.dart';

class SkillMatch {
  final List<String> found, missing;
  int? get percent => found.isEmpty && missing.isEmpty
      ? null
      : (found.length * 100 / (found.length + missing.length)).round();
  SkillMatch._(this.found, this.missing);
  factory SkillMatch(List<String> skills, String resume) {
    final found = <String>[], missing = <String>[];
    final text = resume.replaceAll(RegExp(r'\s+'), ' ');
    for (final skill in skills.toSet()) {
      final pattern = RegExp(
        r'(?<![\w])' + RegExp.escape(skill) + r'(?![\w])',
        caseSensitive: false,
      );
      (pattern.hasMatch(text) ? found : missing).add(skill);
    }
    return SkillMatch._(List.unmodifiable(found), List.unmodifiable(missing));
  }
}

/// The eight most common values. Each job counts once per distinct value.
List<MapEntry<String, int>> topValues(
  List<Job> jobs,
  Iterable<String?> Function(Job) read,
) {
  final counts = <String, int>{};
  for (final job in jobs) {
    for (final item in read(job).nonNulls.toSet()) {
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
