import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/features/jobs/domain/application.dart';
import 'package:jobradar/features/jobs/domain/job.dart';
import 'package:jobradar/features/jobs/presentation/details_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  Future<FakeJobs> open(WidgetTester t, Job job) async {
    final jobs = FakeJobs([job]);
    await t.pumpWidget(MaterialApp(home: DetailsPage(jobs, job.id)));
    await t.pumpAndSettle();
    return jobs;
  }

  testWidgets('tracking a job shows its progress', (t) async {
    final jobs = await open(t, sampleJob(1));
    expect(find.text('Apply on Himalayas'), findsOneWidget);
    await t.tap(find.text('Track'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, 'Applied'));
    await t.enterText(find.byType(TextFormField), 'Follow up');
    await t.ensureVisible(find.text('Save'));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final saved = jobs.stored.single.application!;
    expect((saved.stage, saved.notes), (Stage.applied, 'Follow up'));
    expect(saved.appliedAt, isNotNull);
    expect(find.text('Move to test'), findsOneWidget);
    expect(find.text('Track'), findsNothing);
    expect(find.text('Open on Himalayas'), findsOneWidget);
  });

  testWidgets('moving on keeps private notes and the applied date', (t) async {
    final applied = DateTime.utc(2026);
    final jobs = await open(
      t,
      sampleJob(
        1,
        application: Application(
          Stage.applied,
          notes: 'Follow up',
          appliedAt: applied,
        ),
      ),
    );
    await t.tap(find.text('Move to test'));
    await t.pumpAndSettle();
    final saved = jobs.stored.single.application!;
    expect(saved.stage, Stage.test);
    expect((saved.notes, saved.appliedAt), ('Follow up', applied));
  });

  testWidgets('stop tracking asks first', (t) async {
    final jobs = await open(
      t,
      sampleJob(1, application: const Application(Stage.interview)),
    );
    Future<void> stop(String answer) async {
      await t.tap(find.text('Edit'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Stop tracking'));
      await t.tap(find.text('Stop tracking'));
      await t.pumpAndSettle();
      await t.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(
            answer == 'Cancel' ? TextButton : FilledButton,
            answer,
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    await stop('Cancel');
    expect(jobs.stored.single.application, isNotNull);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await stop('Stop tracking');
    expect(jobs.stored.single.application, isNull);
    expect(find.text('Track'), findsOneWidget);
  });

  testWidgets('a closed job cannot be applied to', (t) async {
    await open(t, sampleJob(1, status: 'EXPIRED'));
    expect(find.text('Closed'), findsOneWidget);
    expect(find.textContaining('Apply on'), findsNothing);
  });

  testWidgets('a failed change is reported and nothing moves', (t) async {
    final jobs = await open(
      t,
      sampleJob(1, application: const Application(Stage.applied)),
    );
    jobs.offline = true;
    await t.tap(find.text('Move to test'));
    await t.pumpAndSettle();
    expect(find.textContaining('Could not complete'), findsOneWidget);
    expect(find.text('Move to test'), findsOneWidget);
  });

  test('facts are readable and never invent a salary', () {
    final plain = Map.fromEntries(
      JobDetails(sampleJob(1)).facts.map((f) => MapEntry(f.$1, f.$2)),
    );
    expect(plain['Salary'], 'Not listed');
    expect(plain.containsKey('Posted'), isFalse);
    final paid = JobDetails(
      Job.fromRow({
        'id': jobId(1),
        'title': 'T',
        'company': 'C',
        'salary_min': 50000,
        'salary_max': 72500,
        'salary_currency': 'USD',
        'posted_at': '2026-12-21T12:00:00Z',
      }),
      salaryPeriod: 'Annual',
      minimumYears: 2,
    ).facts;
    expect(paid, contains(('Salary', 'USD 50,000 to 72,500 annual')));
    expect(paid, contains(('Posted', '21 Dec 2026')));
    expect(paid, contains(('Experience', '2+ years')));
  });

  test('entries stored as SAVED read as To apply', () {
    expect(Stage.parse('SAVED'), Stage.toApply);
    expect(Stage.parse('ASSESSMENT'), Stage.test);
    expect(Stage.parse(null), isNull);
    expect(Stage.offer.next, isNull);
    expect(Stage.rejected.next, isNull);
  });
}
