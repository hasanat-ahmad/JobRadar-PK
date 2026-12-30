import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/core/time_labels.dart';
import 'package:jobradar/features/jobs/domain/application.dart';
import 'package:jobradar/features/notifications/reminders.dart';

import 'support.dart';

void main() {
  test('closing labels count calendar days within a week', () {
    final now = DateTime(2026, 12, 29, 22);
    String? label(DateTime t) => closesLabel(t, now);
    expect(label(DateTime(2026, 12, 29, 23)), 'closes today');
    expect(label(DateTime(2026, 12, 30, 1)), '1 day left');
    expect(label(DateTime(2027, 1, 5, 23)), '7 days left');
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

  group('the phone', () {
    late DateTime now;
    late FakeAlarms alarms;
    late FakeJobs jobs;
    late Reminders reminders;

    setUp(() async {
      FlutterSecureStorage.setMockInitialValues({});
      now = DateTime(2027, 1, 1, 9);
      alarms = FakeAlarms();
      jobs = FakeJobs([
        sampleJob(1, saved: true, expiresAt: DateTime(2027, 1, 10, 23)),
        sampleJob(2, expiresAt: DateTime(2027, 1, 10, 23)),
      ]);
      reminders = Reminders(jobs, alarms, onOpen: (_) {}, now: () => now);
      await reminders.start(after: Future.value());
    });
    tearDown(() => reminders.close());

    Future<void> settle() async {
      await pumpEventQueue();
      await reminders.refresh();
    }

    test('follows saving, tracking and applying', () async {
      final only = alarms.scheduled.values.single;
      expect(only.body, 'Flutter Developer at Fixture closes on 10 Jan 2027');
      expect(only.when, DateTime(2027, 1, 8, 10));

      await jobs.setApplication(jobId(2), const Application(Stage.toApply));
      await settle();
      final both = alarms.scheduled.values.single;
      expect(both.title, '2 jobs closing soon');
      expect(both.path, '/saved');
      expect(
        both.body,
        'Flutter Developer at Fixture, closes 10 Jan 2027\n'
        'Flutter Developer at Fixture, closes 10 Jan 2027',
      );

      await jobs.setApplication(jobId(2), const Application(Stage.applied));
      await jobs.setSaved(jobId(1), false);
      await settle();
      expect(alarms.scheduled, isEmpty);
    });

    test('reminds to follow up once, a week after applying', () async {
      jobs.stored = [
        sampleJob(
          1,
          application: Application(
            Stage.applied,
            appliedAt: DateTime(2027, 1, 1, 20),
          ),
        ),
        sampleJob(
          2,
          application: Application(
            Stage.applied,
            appliedAt: DateTime(2026, 11, 1),
          ),
        ),
      ];
      await reminders.refresh();
      final only = alarms.scheduled.values.single;
      expect(only.when, DateTime(2027, 1, 8, 10));
      expect(only.title, 'Time to follow up');
      expect(only.path, '/job/${jobId(1)}');

      await jobs.setApplication(jobId(1), const Application(Stage.interview));
      await settle();
      expect(alarms.scheduled, isEmpty);
    });

    test('combines closing dates and follow-ups on the same day', () async {
      jobs.stored = [
        ...jobs.stored,
        sampleJob(
          3,
          status: 'EXPIRED',
          application: Application(
            Stage.applied,
            appliedAt: DateTime(2027, 1, 1),
          ),
        ),
      ];
      await reminders.refresh();
      final only = alarms.scheduled.values.single;
      expect(only.title, '2 job reminders');
      expect(only.path, '/applied');
      expect(only.body, endsWith('Follow up: a job that has since closed'));
      await reminders.choose((closing: false, followUp: true));
      await settle();
      expect(alarms.scheduled.values.single.title, 'Time to follow up');
      expect(alarms.scheduled.values.single.path, '/applied');
    });

    test('keeps a due reminder and does not add a second', () async {
      now = DateTime(2027, 1, 8, 10, 2);
      await reminders.refresh();
      expect(alarms.scheduled.length, 1); // Due, but perhaps not shown yet.
      alarms.scheduled.clear();
      await reminders.refresh();
      expect(alarms.scheduled, isEmpty);
    });

    test('keeps what is set while offline', () async {
      jobs.offline = true;
      await reminders.refresh();
      expect(alarms.scheduled.length, 1);
    });

    test('signing out clears them but keeps the choice', () async {
      await reminders.clear();
      expect(alarms.scheduled, isEmpty);
      expect((await reminders.choices()).closing, isTrue);
    });

    test('off stays off until switched on again', () async {
      await reminders.choose((closing: false, followUp: false));
      await reminders.refresh();
      expect(alarms.scheduled, isEmpty);
      expect(await reminders.choose((closing: true, followUp: false)), isTrue);
      await reminders.refresh();
      expect(alarms.scheduled.length, 1);
    });
  });

  test('asks for permission once, and only when there is a reminder', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final alarms = FakeAlarms()..permitted = false;
    final jobs = FakeJobs([
      sampleJob(1, expiresAt: DateTime.now().add(const Duration(days: 9))),
    ]);
    final reminders = Reminders(jobs, alarms, onOpen: (_) {});
    await reminders.start(after: Future.value());
    expect(alarms.asked, 0);
    await jobs.setSaved(jobId(1), true);
    await pumpEventQueue();
    await reminders.refresh();
    await reminders.refresh();
    expect(alarms.asked, 1);
    reminders.close();
  });
}
