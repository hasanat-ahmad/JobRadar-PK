import '../jobs/domain/job.dart';

/// Appearance and alert choices. An empty list means "any".
class Preferences {
  final String theme;
  final bool notify, daily;
  final Map<AlertRule, List<String>> rules;

  const Preferences({
    this.theme = 'system',
    this.notify = false,
    this.daily = false,
    this.rules = const {},
  });

  factory Preferences.fromRow(RowData r) => Preferences(
    theme: r['theme'] ?? 'system',
    notify: r['notification_enabled'] == true,
    daily: r['notification_frequency'] == 'DAILY',
    rules: {
      for (final rule in AlertRule.values) rule: textList(r[rule.column]),
    },
  );

  RowData toRow() => {
    'theme': theme,
    'notification_enabled': notify,
    'notification_frequency': daily ? 'DAILY' : 'SYNC',
    for (final rule in AlertRule.values) rule.column: rules[rule] ?? const [],
  };

  Preferences copyWith({
    String? theme,
    bool? notify,
    bool? daily,
    Map<AlertRule, List<String>>? rules,
  }) => Preferences(
    theme: theme ?? this.theme,
    notify: notify ?? this.notify,
    daily: daily ?? this.daily,
    rules: rules ?? this.rules,
  );

  /// Whether an alert would be sent for [job]. Keep in step with
  /// radar.enqueue() in 001_core.sql, which decides on the server.
  bool wouldAlert(Job job) {
    bool any(AlertRule rule, bool Function(String) test) {
      final wanted = rules[rule] ?? const [];
      return wanted.isEmpty || wanted.any(test);
    }

    final location = (job.location ?? '').toLowerCase();
    return any(
          AlertRule.categories,
          (v) => v == job.category || job.category == 'BOTH',
        ) &&
        any(AlertRule.levels, (v) => v == job.experience) &&
        any(AlertRule.workModes, (v) => v == job.workMode) &&
        any(AlertRule.employment, (v) => v == job.employment) &&
        any(AlertRule.locations, (v) => location.contains(v.toLowerCase()));
  }

  /// Adds or removes every stored spelling behind one choice.
  Preferences toggle(AlertRule rule, List<String> values) {
    final current = {...?rules[rule]};
    values.any(current.contains)
        ? current.removeAll(values)
        : current.addAll(values);
    return copyWith(rules: {...rules, rule: current.toList()});
  }
}

/// Alerts compare whole values, so a choice lists each spelling sources use.
enum AlertRule {
  categories('Field', 'preferred_categories', {
    'Mobile': ['MOBILE_DEVELOPMENT'],
    'AI/ML': ['AI_ML'],
  }),
  levels('Level', 'preferred_experience_levels', {
    'Internship': ['Internship'],
    'Junior': ['Junior'],
    'Mid': ['Mid'],
    'Senior': ['Senior'],
  }),
  workModes('Where', 'preferred_work_modes', {
    'Remote': ['Remote'],
    'Hybrid': ['Hybrid'],
    'On site': ['Onsite'],
  }),
  employment('Type', 'preferred_employment_types', {
    'Full time': ['Full Time'],
    'Part time': ['Part Time'],
    'Contract': ['Contractor', 'Contract'],
    'Internship': ['Intern', 'Internship'],
  }),
  locations('Locations, separated by commas', 'preferred_locations', {});

  const AlertRule(this.label, this.column, this.choices);
  final String label, column;
  final Map<String, List<String>> choices;
}
