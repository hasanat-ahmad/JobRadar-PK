import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/application.dart';
import '../domain/job.dart';
import '../domain/jobs_repository.dart';

class DetailsState {
  final JobDetails? details;
  final bool failed;
  const DetailsState({this.details, this.failed = false});
}

class DetailsCubit extends Cubit<DetailsState> {
  final JobsRepository repository;
  final String id;
  late final StreamSubscription<JobChange> _changes;

  DetailsCubit(this.repository, this.id) : super(const DetailsState()) {
    _changes = repository.changes.where((c) => c.id == id).listen((change) {
      final details = state.details;
      if (details != null) {
        emit(DetailsState(details: details.withJob(change.apply(details.job))));
      }
    });
  }

  Future<void> load() async {
    emit(const DetailsState());
    try {
      final details = await repository.details(id);
      if (!isClosed) emit(DetailsState(details: details));
    } catch (_) {
      if (!isClosed) emit(const DetailsState(failed: true));
    }
  }

  Future<void> toggleSaved() =>
      repository.setSaved(id, !state.details!.job.saved);

  Future<void> track(Stage stage, {String? notes}) {
    final now = DateTime.now();
    final current = state.details!.job.application;
    return repository.setApplication(
      id,
      (current ?? const Application(Stage.toApply)).moveTo(
        stage,
        notes: notes,
        now: now,
      ),
    );
  }

  Future<void> stopTracking() => repository.setApplication(id, null);

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
