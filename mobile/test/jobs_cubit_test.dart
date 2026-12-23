import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/features/jobs/domain/application.dart';
import 'package:jobradar/features/jobs/domain/job_query.dart';
import 'package:jobradar/features/jobs/presentation/jobs_cubit.dart';

import 'support.dart';

void main() {
  const all = JobQuery(JobList.all);
  JobsCubit open(FakeJobs jobs, JobQuery query) {
    final cubit = JobsCubit(jobs, query);
    addTearDown(cubit.close);
    return cubit;
  }

  test('loads page by page', () async {
    final cubit = open(FakeJobs(List.generate(21, sampleJob)), all);
    await cubit.search(all);
    expect(cubit.state.jobs.length, 20);
    expect(cubit.state.more, isTrue);
    await cubit.loadMore();
    expect(cubit.state.jobs.length, 21);
    expect(cubit.state.more, isFalse);
  });

  test('a job pushed onto the next page by new arrivals shows once', () async {
    final jobs = FakeJobs(List.generate(25, sampleJob));
    final cubit = open(jobs, all);
    await cubit.search(all);
    jobs.stored = [sampleJob(99), ...jobs.stored];
    await cubit.loadMore();
    final ids = cubit.state.jobs.map((j) => j.id);
    expect(ids.toSet().length, ids.length);
  });

  test('saving updates the row without reloading or losing pages', () async {
    final jobs = FakeJobs(List.generate(30, sampleJob));
    final cubit = open(jobs, all);
    await cubit.search(all);
    await cubit.loadMore();
    final requests = jobs.queries.length;
    await jobs.setSaved(jobId(25), true);
    await pumpEventQueue();
    expect(cubit.state.jobs.length, 30);
    expect(cubit.state.jobs[25].saved, isTrue);
    expect(jobs.queries.length, requests);
  });

  test('saved list follows changes made on other screens', () async {
    const saved = JobQuery(JobList.saved);
    final jobs = FakeJobs([sampleJob(1, saved: true), sampleJob(2)]);
    final cubit = open(jobs, saved);
    await cubit.search(saved);
    await jobs.setSaved(jobId(2), true);
    await pumpEventQueue();
    expect(cubit.state.jobs.length, 2);
    await jobs.setSaved(jobId(1), false);
    await pumpEventQueue();
    expect(cubit.state.jobs.single.id, jobId(2));
  });

  test('a job leaves a stage tab when it moves on', () async {
    const applied = JobQuery(JobList.applied, stages: StageGroup.applied);
    final jobs = FakeJobs([
      sampleJob(1, application: const Application(Stage.applied)),
    ]);
    final cubit = open(jobs, applied);
    await cubit.search(applied);
    expect(cubit.state.jobs.length, 1);
    await jobs.setApplication(jobId(1), const Application(Stage.interview));
    await pumpEventQueue();
    expect(cubit.state.jobs, isEmpty);
  });

  test('failure keeps the jobs on screen and can be retried', () async {
    final jobs = FakeJobs([sampleJob(1)]);
    final cubit = open(jobs, all);
    await cubit.search(all);
    jobs.offline = true;
    expect(await cubit.refresh(), isFalse);
    expect(cubit.state.jobs.length, 1);
    expect(cubit.state.failed, isTrue);
    jobs.offline = false;
    await cubit.retry();
    expect(cubit.state.failed, isFalse);
  });

  test('a new search replaces results from the previous one', () async {
    final jobs = FakeJobs([sampleJob(1), sampleJob(2, saved: true)]);
    final cubit = open(jobs, all);
    final next = all.copyWith(text: 'ios');
    await Future.wait([cubit.search(all), cubit.search(next)]);
    expect(cubit.state.query.text, 'ios');
    expect(cubit.state.loading, isFalse);
  });
}
