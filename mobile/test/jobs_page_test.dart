import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/app/router.dart';
import 'package:jobradar/app/theme.dart';
import 'package:jobradar/features/jobs/domain/application.dart';
import 'package:jobradar/features/jobs/domain/job_query.dart';
import 'package:jobradar/features/sources/source_health.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> open(
    WidgetTester t,
    FakeJobs jobs, {
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Overview overview = const Overview(active: 27, mobile: 10, ai: 17),
    FakeAlarms? alarms,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(
      MaterialApp(
        theme: design(brightness),
        home: Workspace(
          fakeServices(jobs, overview: overview, alarms: alarms),
          (_) {},
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('search, category and filters combine and clear', (t) async {
    final jobs = FakeJobs([sampleJob(1)]);
    await open(t, jobs);
    JobQuery last() => jobs.queries.last.$1;
    await t.tap(find.byTooltip('Search'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Flutter');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    await t.tap(find.text('Mobile 10'));
    await t.pumpAndSettle();
    expect((last().text, last().category), ('Flutter', Category.mobile));

    await t.tap(find.byTooltip('Filters'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, 'Internships first'));
    await t.tap(find.widgetWithText(ChoiceChip, 'Junior'));
    await t.pump();
    await t.tap(find.text('Show jobs'));
    await t.pumpAndSettle();
    expect(last().filters, {JobFilter.experience: 'Junior'});
    expect(last().sort, JobSort.junior);
    expect(last().text, 'Flutter');

    await t.tap(find.text('Clear 1 filter'));
    await t.pumpAndSettle();
    expect(last().filters, isEmpty);
    await t.tap(find.byTooltip('Close search'));
    await t.pumpAndSettle();
    expect(last().text, isEmpty);
  });

  testWidgets('an invalid salary keeps the sheet open', (t) async {
    final jobs = FakeJobs([sampleJob(1)]);
    await open(t, jobs);
    await t.tap(find.byTooltip('Filters'));
    await t.pumpAndSettle();
    final salary = find.widgetWithText(TextFormField, 'Minimum salary');
    await t.ensureVisible(salary);
    await t.enterText(salary, 'lots');
    await t.tap(find.text('Show jobs'));
    await t.pumpAndSettle();
    expect(find.textContaining('Enter a number'), findsOneWidget);
    expect(jobs.queries.length, 1);
  });

  testWidgets('returning from a job keeps the scroll position', (t) async {
    final jobs = FakeJobs(
      List.generate(20, (n) => sampleJob(n, title: 'Role $n')),
    );
    await open(t, jobs);
    await t.scrollUntilVisible(
      find.text('Role 15'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    final before = t.getTopLeft(find.text('Role 15'));
    await t.tap(find.text('Role 15'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Save'));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('Role 15')), before);
    expect(jobs.queries.length, 1);
    expect(jobs.stored[15].saved, isTrue);
  });

  testWidgets('saving a job adds it to the Saved tab', (t) async {
    final jobs = FakeJobs([sampleJob(1), sampleJob(2, title: 'Other role')]);
    await open(t, jobs);
    await t.tap(find.text('Saved'));
    await t.pumpAndSettle();
    expect(find.textContaining('Tap the bookmark'), findsOneWidget);
    await t.tap(find.text('Jobs'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Save').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Saved'));
    await t.pumpAndSettle();
    expect(find.text('Flutter Developer'), findsOneWidget);
    expect(find.text('Other role'), findsNothing);
  });

  testWidgets('rows show a closing date until the job is applied to', (
    t,
  ) async {
    final soon = DateTime.now().add(const Duration(days: 3));
    final jobs = FakeJobs([
      sampleJob(1, expiresAt: soon),
      sampleJob(
        2,
        expiresAt: soon,
        application: const Application(Stage.applied),
      ),
      sampleJob(3, expiresAt: soon.add(const Duration(days: 20))),
    ]);
    await open(t, jobs);
    expect(find.textContaining('closes in 3 days'), findsOneWidget);
  });

  testWidgets('saving a job that closes sets a reminder that opens it', (
    t,
  ) async {
    final alarms = FakeAlarms();
    await open(
      t,
      FakeJobs([
        sampleJob(1, expiresAt: DateTime.now().add(const Duration(days: 9))),
      ]),
      alarms: alarms,
    );
    expect(alarms.scheduled, isEmpty);
    await t.tap(find.byTooltip('Save'));
    await t.pumpAndSettle();
    final path = alarms.scheduled.values.single.path;
    expect(path, '/job/${jobId(1)}');
    alarms.tap!(path);
    await t.pumpAndSettle();
    expect(find.text('Build screens and ship them.'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    alarms.tap!('/saved');
    await t.pumpAndSettle();
    expect(find.text('Saved').hitTestable(), findsNWidgets(2));
  });

  testWidgets('applications filter by stage', (t) async {
    final jobs = FakeJobs([
      sampleJob(1, title: 'One', application: const Application(Stage.applied)),
      sampleJob(2, title: 'Two', application: const Application(Stage.offer)),
      sampleJob(
        3,
        title: 'Three',
        application: const Application(Stage.rejected),
      ),
    ]);
    await open(t, jobs);
    await t.tap(find.text('Applied'));
    await t.pumpAndSettle();
    expect(find.text('Three'), findsOneWidget);
    await t.ensureVisible(find.text('Closed'));
    await t.tap(find.text('Closed'));
    await t.pumpAndSettle();
    expect(find.text('Three'), findsOneWidget);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('late sources are announced and explained', (t) async {
    await open(
      t,
      FakeJobs([sampleJob(1)]),
      overview: const Overview(active: 1, needAttention: 2),
    );
    expect(find.textContaining('2 sources are behind'), findsOneWidget);
  });

  testWidgets('every listing credits its provider', (t) async {
    await open(t, FakeJobs([sampleJob(1), sampleJob(2)]));
    expect(find.widgetWithText(TextButton, 'Himalayas'), findsNWidgets(2));
  });

  for (final (size, scale, brightness) in [
    (const Size(320, 640), 1.0, Brightness.dark),
    (const Size(360, 780), 2.0, Brightness.light),
    (const Size(1024, 768), 1.0, Brightness.light),
  ]) {
    testWidgets('fits $size at ${scale}x text', (t) async {
      final jobs = FakeJobs([
        sampleJob(
          1,
          title: 'Senior Machine Learning Engineer, Applied Research Platform',
          company: 'A Company With A Rather Long Registered Name',
          saved: true,
          application: Application(Stage.test, appliedAt: DateTime(2026)),
          skills: const ['Flutter', 'Dart'],
        ),
      ]);
      await open(t, jobs, size: size, textScale: scale, brightness: brightness);
      for (final tab in ['Saved', 'Applied', 'Settings', 'Jobs']) {
        await t.tap(find.text(tab).last);
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Filters').first);
      await t.pumpAndSettle();
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      await t.tap(find.textContaining('Applied Research').first);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Compare skills'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(t.takeException(), isNull);
    });
  }
}
