import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/core/config.dart';
import 'package:jobradar/core/links.dart';
import 'package:jobradar/core/time_labels.dart';

void main() {
  test('only hosted projects and publishable keys are accepted', () {
    expect(
      validConfig(
        'https://abcdefghijklmnopqrst.supabase.co',
        'sb_publishable_abcdefghijklm',
      ),
      isTrue,
    );
    expect(validConfig('https://localhost', 'service_role'), isFalse);
  });

  test('links open approved HTTPS hosts only', () {
    expect(jobPath('bad'), isNull);
    expect(safeLink('https://himalayas.app/jobs/1'), isNotNull);
    for (final bad in [
      'javascript:alert(1)',
      'https://himalayas.app@evil.com',
      'http://himalayas.app',
      'https://himalayas.app.evil.com/',
      'https://himalayas.app:8443/jobs/1',
      'https://careers.example.org/1',
    ]) {
      expect(safeLink(bad), isNull, reason: bad);
    }
  });

  test('a newly approved source opens without an app update', () {
    approveHosts(['jobs.example.net', 'localhost', '127.0.0.1', 'a.b/c', '*']);
    expect(safeLink('https://jobs.example.net/1'), isNotNull);
    expect(safeLink('http://jobs.example.net/1'), isNull);
    expect(safeLink('https://localhost/1'), isNull);
    expect(safeLink('https://127.0.0.1/1'), isNull);
  });

  test('ages use elapsed time across time zone offsets', () {
    final now = DateTime.utc(2026, 12, 22, 8);
    String age(Object? v) => elapsedLabel(parseTime(v), now);
    expect(age(null), '');
    expect(age('2026-12-22T12:59:55+05:00'), 'now');
    expect(age('2026-12-22T12:45:00+05:00'), '15m');
    expect(age('2026-12-22T00:00:00Z'), '8h');
    expect(age('2026-12-20T00:00:00Z'), '2d');
  });
}
