import '../../core/links.dart';
import '../../core/time_labels.dart';
import '../jobs/domain/job.dart';
import 'alarms.dart';

/// 10:00 two days before closing, or the day before when that has passed.
/// Null when there is nothing left to schedule. [last] is the time already
/// used for this job, so nobody is reminded twice.
DateTime? reminderTime(DateTime closes, DateTime now, {DateTime? last}) {
  final day = closes.toLocal();
  DateTime before(int days) =>
      DateTime(day.year, day.month, day.day - days, 10);
  final first = before(2), second = before(1);
  if (first.isAfter(now)) return first;
  if (last != null && !last.isAfter(now)) return null;
  // A job can close in the night, before 10:00.
  return second.isAfter(now) && second.isBefore(closes) ? second : null;
}

/// One notification for every job due at [when]. Android may allow a rarely
/// opened app a single alarm a day, so separate ones could arrive late.
Reminder reminderFor(List<Job> jobs, DateTime when) {
  String line(Job j) => '${j.title} at ${j.company}';
  final first = jobs.first;
  if (jobs.length == 1) {
    return Reminder(
      path: jobPath(first.id)!,
      title: 'Closing soon',
      body: '${line(first)} closes on ${dateLabel(first.expiresAt!)}',
      when: when,
    );
  }
  return Reminder(
    path: jobs.any((j) => j.saved) ? '/saved' : '/applied',
    title: '${jobs.length} jobs closing soon',
    body: [for (final j in jobs) '${line(j)}, ${dateLabel(j.expiresAt!)}']
        .join('\n'),
    when: when,
  );
}
