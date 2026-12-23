import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/job.dart';
import '../domain/job_query.dart';
import '../domain/jobs_repository.dart';

const pageSize = 20;

class JobsState {
  final JobQuery query;
  final List<Job> jobs;
  final bool loading, more, failed;
  const JobsState(
    this.query, {
    this.jobs = const [],
    this.loading = false,
    this.more = false,
    this.failed = false,
  });
}

/// One list of jobs. Saving or tracking a job updates its row in place, so
/// the reader never loses their position.
class JobsCubit extends Cubit<JobsState> {
  final JobsRepository repository;
  late final StreamSubscription<JobChange> _changes;
  int _request = 0;

  JobsCubit(this.repository, JobQuery query) : super(JobsState(query)) {
    _changes = repository.changes.listen(_apply);
  }

  /// Starts a new search.
  Future<void> search(JobQuery query) async {
    emit(JobsState(query, loading: true));
    await _load(start: 0, count: pageSize);
  }

  Future<void> loadMore() async {
    if (state.loading || !state.more) return;
    emit(_with(loading: true));
    await _load(start: state.jobs.length, count: pageSize);
  }

  /// Reloads everything on screen without clearing it. False on failure.
  Future<bool> refresh() async {
    final shown = state.jobs.length;
    await _load(start: 0, count: shown > pageSize ? shown : pageSize);
    return !state.failed;
  }

  Future<void> retry() => state.jobs.isEmpty ? search(state.query) : refresh();

  Future<void> _load({required int start, required int count}) async {
    final request = ++_request;
    bool stale() => isClosed || request != _request;
    try {
      final page = await repository.page(
        state.query,
        start: start,
        count: count,
      );
      if (stale()) return;
      final kept = start == 0 ? const <Job>[] : state.jobs;
      final known = {for (final job in kept) job.id};
      emit(
        JobsState(
          state.query,
          jobs: List.unmodifiable([
            ...kept,
            ...page.where((job) => known.add(job.id)),
          ]),
          more: page.length == count,
        ),
      );
    } catch (_) {
      if (!stale()) emit(_with(failed: true));
    }
  }

  void _apply(JobChange change) {
    final present = state.jobs.any((job) => job.id == change.id);
    if (!present) {
      // Newly saved or tracked elsewhere, so it may now belong here.
      if (state.query.list != JobList.all) refresh();
      return;
    }
    final jobs = [
      for (final job in state.jobs)
        job.id == change.id ? change.apply(job) : job,
    ].where(state.query.keeps);
    emit(_with(jobs: List.unmodifiable(jobs), loading: state.loading));
  }

  JobsState _with({
    List<Job>? jobs,
    bool loading = false,
    bool failed = false,
  }) => JobsState(
    state.query,
    jobs: jobs ?? state.jobs,
    more: state.more,
    loading: loading,
    failed: failed,
  );

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
