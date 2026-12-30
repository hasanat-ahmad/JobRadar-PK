import 'dart:async';

import 'package:jobradar/app/services.dart';
import 'package:jobradar/features/jobs/domain/application.dart';
import 'package:jobradar/features/jobs/domain/job.dart';
import 'package:jobradar/features/jobs/domain/job_query.dart';
import 'package:jobradar/features/jobs/domain/jobs_repository.dart';
import 'package:jobradar/features/notifications/alarms.dart';
import 'package:jobradar/features/settings/account_repository.dart';
import 'package:jobradar/features/settings/preferences.dart';
import 'package:jobradar/features/sources/source_health.dart';
import 'package:jobradar/features/sources/sources_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Client extends Mock implements SupabaseClient {}

class Auth extends Mock implements GoTrueClient {}

class Account extends Mock implements AccountRepository {}

class Sources extends Mock implements SourcesRepository {}

String jobId(int n) => '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}';

Job sampleJob(
  int n, {
  String title = 'Flutter Developer',
  String company = 'Fixture',
  String? experience = 'Junior',
  bool saved = false,
  String status = 'ACTIVE',
  String? category,
  Application? application,
  List<String> skills = const [],
  DateTime? expiresAt,
}) => Job(
  id: jobId(n),
  title: title,
  company: company,
  experience: experience,
  workMode: 'Remote',
  location: 'Pakistan',
  attribution: 'Himalayas Mobile',
  applyUrl: 'https://himalayas.app/companies/fixture/jobs/$n',
  status: status,
  category: category,
  discoveredAt: DateTime.now().subtract(Duration(hours: n * 3 + 2)),
  saved: saved,
  application: application,
  skills: skills,
  expiresAt: expiresAt,
);

/// Behaves like the server for one user, without a network.
class FakeJobs implements JobsRepository {
  List<Job> stored;
  final queries = <(JobQuery, int, int)>[];
  bool offline = false;
  final _changes = StreamController<JobChange>.broadcast();
  FakeJobs(this.stored);

  @override
  Stream<JobChange> get changes => _changes.stream;

  @override
  Future<List<Job>> page(
    JobQuery query, {
    required int start,
    required int count,
  }) async {
    queries.add((query, start, count));
    if (offline) throw StateError('offline');
    return stored.where(query.keeps).skip(start).take(count).toList();
  }

  @override
  Future<JobDetails> details(String id) async {
    if (offline) throw StateError('offline');
    return JobDetails(
      stored.firstWhere((j) => j.id == id),
      description: 'Build screens and ship them.',
      matchedOn: const ['Flutter'],
    );
  }

  void _change(String id, Job Function(Job) apply) {
    if (offline) throw StateError('offline');
    stored = [for (final j in stored) j.id == id ? apply(j) : j];
    _changes.add(JobChange(id, apply));
  }

  @override
  Future<void> setSaved(String id, bool saved) async =>
      _change(id, (j) => j.withSaved(saved));

  @override
  Future<void> setApplication(String id, Application? application) async =>
      _change(id, (j) => j.withApplication(application));

  @override
  Future<List<Job>> closing() async {
    if (offline) throw StateError('offline');
    return [
      for (final j in stored)
        if (j.expiresAt != null && (j.saved || j.application != null))
          if (j.awaitsApplying) j,
    ];
  }

  @override
  Future<List<AwaitingReply>> awaitingReply() async {
    if (offline) throw StateError('offline');
    return [
      for (final j in stored)
        if (j.application case Application(
          stage: Stage.applied,
          :final appliedAt?,
        ))
          AwaitingReply(
            j.id,
            appliedAt,
            title: j.active ? j.title : null,
            company: j.active ? j.company : null,
          ),
    ];
  }

  @override
  Future<List<Job>> alertable() async => stored;

  @override
  Future<List<Job>> sample() async => stored;
}

/// A phone that records what would be scheduled.
class FakeAlarms implements Alarms {
  final scheduled = <int, Reminder>{};
  bool permitted = true;
  int asked = 0;
  void Function(String)? tap;

  @override
  Future<String?> open(void Function(String path) onTap) async {
    tap = onTap;
    return null;
  }

  @override
  Future<bool> allowed() async => permitted;
  @override
  Future<bool> ask() async {
    asked++;
    return permitted;
  }

  @override
  Future<void> set(Reminder r) async => scheduled[r.id] = r;
  @override
  Future<Set<int>> pending() async => scheduled.keys.toSet();
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
}

Services fakeServices(
  JobsRepository jobs, {
  Overview overview = const Overview(active: 27, mobile: 10, ai: 17),
  Preferences preferences = const Preferences(),
  Alarms? alarms,
}) {
  final account = Account(), sources = Sources();
  when(account.preferences).thenAnswer((_) async => preferences);
  when(sources.overview).thenAnswer((_) async => overview);
  when(sources.approvedHosts).thenAnswer((_) async => []);
  return Services(Client(), jobs, sources, account, alarms ?? FakeAlarms());
}
