import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/core/time_labels.dart';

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
}
