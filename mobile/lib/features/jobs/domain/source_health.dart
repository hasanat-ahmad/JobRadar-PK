import 'jobs.dart';

enum SourceHealth { pending, waiting, healthy, overdue, failed }

extension SourceStatus on RowData {
  SourceHealth healthAt(DateTime now) {
    if (this['enabled'] != true) return SourceHealth.pending;
    if ((this['consecutive_failures'] as int? ?? 0) > 0) {
      return SourceHealth.failed;
    }
    final last = DateTime.tryParse('${this['last_success_at']}');
    final interval = this['collection_interval'] as int?;
    if (last == null || interval == null || interval <= 0) {
      return SourceHealth.waiting;
    }
    // Allow the next two-hour worker slot plus 15 minutes of scheduling jitter.
    final deadline = last.add(Duration(minutes: interval + 135));
    return now.isAfter(deadline) ? SourceHealth.overdue : SourceHealth.healthy;
  }

  String get cadence {
    final minutes = this['collection_interval'] as int?;
    if (minutes == null || minutes <= 0) return 'Schedule unavailable';
    if (minutes == 1440) return 'Daily';
    if (minutes == 60) return 'Hourly';
    if (minutes % 60 == 0) return 'Every ${minutes ~/ 60} hours';
    return 'Every $minutes min';
  }
}

extension SourceHealthLabel on SourceHealth {
  bool get needsAttention =>
      this == SourceHealth.failed || this == SourceHealth.overdue;
  String get label => switch (this) {
    SourceHealth.pending => 'Pending review',
    SourceHealth.waiting => 'Awaiting first sync',
    SourceHealth.healthy => 'Up to date',
    SourceHealth.overdue => 'Overdue',
    SourceHealth.failed => 'Last attempt failed',
  };
}
