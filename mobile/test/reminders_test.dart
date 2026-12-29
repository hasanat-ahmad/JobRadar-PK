import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/core/time_labels.dart';
import 'package:jobradar/features/notifications/reminders.dart';

void main() {
  test('closing labels count calendar days within a week', () {
    final now = DateTime(2026, 12, 29, 22);
    String? label(DateTime t) => closesLabel(t, now);
    expect(label(DateTime(2026, 12, 29, 23)), 'closes today');
    expect(label(DateTime(2026, 12, 30, 1)), 'closes tomorrow');
    expect(label(DateTime(2027, 1, 5, 23)), 'closes in 7 days');
    expect(label(DateTime(2027, 1, 6)), isNull);
    expect(label(DateTime(2026, 12, 29, 21)), isNull);
    expect(closesLabel(null, now), isNull);
  });

  test('reminds two days before, else the day before, never twice', () {
    final closes = DateTime(2027, 1, 10, 23), first = DateTime(2027, 1, 8, 10);
    final second = DateTime(2027, 1, 9, 10);
    expect(reminderTime(closes, DateTime(2027, 1, 1)), first);
    expect(reminderTime(closes, DateTime(2027, 1, 8, 11)), second);
    expect(reminderTime(closes, DateTime(2027, 1, 8, 11), last: first), isNull);
    expect(
      reminderTime(closes, DateTime(2027, 1, 8, 11), last: second),
      second,
    );
    expect(reminderTime(closes, DateTime(2027, 1, 9, 11)), isNull);
  });
}
