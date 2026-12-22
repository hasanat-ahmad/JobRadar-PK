import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/features/jobs/domain/source_health.dart';
import 'package:jobradar/features/jobs/domain/jobs.dart';

void main() {
  final now = DateTime.utc(2026, 12, 22, 12);
  RowData source(int minutes, int hoursAgo) => {
    'enabled': true,
    'collection_interval': minutes,
    'last_success_at': now
        .subtract(Duration(hours: hoursAgo))
        .toIso8601String(),
  };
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
    final row = source(120, 1)..remove('last_success_at');
    expect(row.healthAt(now), SourceHealth.waiting);
    row['consecutive_failures'] = 1;
    expect(row.healthAt(now), SourceHealth.failed);
    row['enabled'] = false;
    expect(row.healthAt(now), SourceHealth.pending);
    expect(row.healthAt(now).needsAttention, isFalse);
  });
}
