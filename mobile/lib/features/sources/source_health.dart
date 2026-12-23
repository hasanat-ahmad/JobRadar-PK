import '../../core/time_labels.dart';

enum SourceHealth {
  pending('Pending review'),
  waiting('Awaiting first sync'),
  healthy('Up to date'),
  overdue('Overdue'),
  failed('Last attempt failed');

  const SourceHealth(this.label);
  final String label;
  bool get needsAttention => this == failed || this == overdue;
}

/// A monitored job source, limited to what members may see.
class JobSource {
  final String name;
  final bool enabled;
  final int? interval;
  final int failures, jobCount;
  final DateTime? lastAttempt, lastSuccess;

  const JobSource(
    this.name, {
    this.enabled = true,
    this.interval,
    this.failures = 0,
    this.jobCount = 0,
    this.lastAttempt,
    this.lastSuccess,
  });

  factory JobSource.fromRow(Map<String, dynamic> r) => JobSource(
    r['name'],
    enabled: r['enabled'] == true,
    interval: r['collection_interval'],
    failures: r['consecutive_failures'] ?? 0,
    jobCount: r['job_count'] ?? 0,
    lastAttempt: parseTime(r['last_attempt_at']),
    lastSuccess: parseTime(r['last_success_at']),
  );

  SourceHealth healthAt(DateTime now) {
    if (!enabled) return SourceHealth.pending;
    if (failures > 0) return SourceHealth.failed;
    final minutes = interval ?? 0;
    if (lastSuccess == null || minutes <= 0) return SourceHealth.waiting;
    // Allow the next two-hour worker slot plus 15 minutes of scheduling jitter.
    final deadline = lastSuccess!.add(Duration(minutes: minutes + 135));
    return now.isAfter(deadline) ? SourceHealth.overdue : SourceHealth.healthy;
  }

  String get cadence => switch (interval) {
    null || <= 0 => 'Schedule unavailable',
    1440 => 'Daily',
    60 => 'Hourly',
    final m when m % 60 == 0 => 'Every ${m ~/ 60} hours',
    final m => 'Every $m min',
  };
}

/// Totals for active jobs, and whether collection is keeping up.
class Overview {
  final int active, today, mobile, ai, internships, remote;
  final int monitored, needAttention;
  final DateTime? lastSync;

  const Overview({
    this.active = 0,
    this.today = 0,
    this.mobile = 0,
    this.ai = 0,
    this.internships = 0,
    this.remote = 0,
    this.monitored = 0,
    this.needAttention = 0,
    this.lastSync,
  });

  factory Overview.from(
    Map<String, dynamic> totals,
    List<JobSource> sources,
    DateTime now,
  ) {
    final enabled = sources.where((s) => s.enabled);
    final times = enabled.map((s) => s.lastSuccess).nonNulls.toList()..sort();
    return Overview(
      active: totals['active'] ?? 0,
      today: totals['today'] ?? 0,
      mobile: totals['mobile'] ?? 0,
      ai: totals['ai'] ?? 0,
      internships: totals['internships'] ?? 0,
      remote: totals['remote'] ?? 0,
      monitored: enabled.length,
      needAttention: enabled
          .where((s) => s.healthAt(now).needsAttention)
          .length,
      lastSync: times.lastOrNull,
    );
  }
}
