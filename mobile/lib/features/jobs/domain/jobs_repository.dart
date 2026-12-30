import 'application.dart';
import 'job.dart';
import 'job_query.dart';

/// A saved or tracked change, so every open list can update in place.
class JobChange {
  final String id;
  final Job Function(Job) apply;
  const JobChange(this.id, this.apply);
}

abstract interface class JobsRepository {
  Stream<JobChange> get changes;
  Future<List<Job>> page(
    JobQuery query, {
    required int start,
    required int count,
  });
  Future<JobDetails> details(String id);
  Future<void> setSaved(String id, bool saved);

  /// Null stops tracking and deletes the private notes.
  Future<void> setApplication(String id, Application? application);

  /// Open jobs the user saved or means to apply to, soonest closing first.
  Future<List<Job>> closing();

  /// Active jobs with the facts alerts are matched on.
  Future<List<Job>> alertable();

  /// Recent active jobs for the insights page.
  Future<List<Job>> sample();
}
