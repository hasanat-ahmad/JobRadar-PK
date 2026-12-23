import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/features/sources/source_health.dart';

void main() {
  final now = DateTime.utc(2026, 12, 22, 12);
  JobSource source(int minutes, int hoursAgo) => JobSource(
    'Feed',
    interval: minutes,
    lastSuccess: now.subtract(Duration(hours: hoursAgo)),
  );
  test('daily feeds stay healthy between runs', () {
    expect(source(1440, 20).healthAt(now), SourceHealth.healthy);
    expect(source(1440, 27).healthAt(now), SourceHealth.overdue);
    expect(source(1440, 20).cadence, 'Daily');
  });
  test('the same timestamp can be stale for a faster feed', () {
    expect(source(120, 5).healthAt(now).needsAttention, isTrue);
    expect(source(360, 5).healthAt(now).needsAttention, isFalse);
    expect(source(360, 5).cadence, 'Every 6 hours');
  });
  test('first sync, current failures and disabled sources are distinct', () {
    expect(
      const JobSource('Feed', interval: 120).healthAt(now),
      SourceHealth.waiting,
    );
    const failing = JobSource('Feed', interval: 120, failures: 1);
    expect(failing.healthAt(now), SourceHealth.failed);
    const disabled = JobSource('Feed', enabled: false, failures: 1);
    expect(disabled.healthAt(now), SourceHealth.pending);
    expect(disabled.healthAt(now).needsAttention, isFalse);
  });
  test('overview counts enabled sources and the latest success', () {
    final overview = Overview.from(
      {'active': 5},
      [
        source(120, 1),
        source(120, 9),
        const JobSource('Pending', enabled: false),
      ],
      now,
    );
    expect((overview.active, overview.monitored), (5, 2));
    expect(overview.needAttention, 1);
    expect(overview.lastSync, now.subtract(const Duration(hours: 1)));
  });
}
