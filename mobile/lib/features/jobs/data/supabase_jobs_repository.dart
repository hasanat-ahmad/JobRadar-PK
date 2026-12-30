import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/application.dart';
import '../domain/job.dart';
import '../domain/job_query.dart';
import '../domain/jobs_repository.dart';

class SupabaseJobsRepository implements JobsRepository {
  final SupabaseClient client;
  final _changes = StreamController<JobChange>.broadcast();
  SupabaseJobsRepository(this.client);

  @override
  Stream<JobChange> get changes => _changes.stream;

  @override
  Future<List<Job>> page(
    JobQuery query, {
    required int start,
    required int count,
  }) async {
    var q = client.from('listings').select();
    if (query.list == JobList.saved) q = q.eq('saved', true);
    if (query.list == JobList.applied) {
      q = query.stages.stages.isEmpty
          ? q.not('application_status', 'is', null)
          : q.inFilter('application_status', [
              for (final stage in query.stages.stages) ...stage.codes,
            ]);
    }
    if (query.list == JobList.all &&
        !query.filters.containsKey(JobFilter.status)) {
      q = q.eq('status', 'ACTIVE');
    }
    if (query.category.code != null) {
      q = q.inFilter('category', [query.category.code!, 'BOTH']);
    }
    if (query.text.isNotEmpty) {
      q = q.ilike('search_text', '%${query.text}%');
    }
    for (final MapEntry(key: filter, :value) in query.filters.entries) {
      q = switch (filter) {
        JobFilter.salary => q.gte(filter.column, num.parse(value)),
        JobFilter.found || JobFilter.posted => q.gte(
          filter.column,
          DateTime.now()
              .toUtc()
              .subtract(Duration(days: int.parse(value)))
              .toIso8601String(),
        ),
        JobFilter.skill => q.contains(filter.column, [value]),
        JobFilter.status => q.eq(filter.column, value),
        _ => q.ilike(filter.column, '%$value%'),
      };
    }
    if (query.sort == JobSort.closing) {
      // Dates already past would otherwise come first.
      q = q.or('expires_at.is.null,expires_at.gt.$_now');
    }
    final rows = await q
        .order(query.sort.column, ascending: query.sort.ascending)
        .order('discovered_at', ascending: false)
        .order('id')
        .range(start, start + count - 1);
    return rows.map(Job.fromRow).toList();
  }

  @override
  Future<JobDetails> details(String id) async {
    final (listing, job, refs) = await (
      client.from('listings').select().eq('id', id).single(),
      client
          .from('jobs')
          .select(
            'description,salary_period,minimum_experience,maximum_experience,classification_reasons',
          )
          .eq('id', id)
          .single(),
      client.from('job_sources').select('sources(name)').eq('job_id', id),
    ).wait;
    return JobDetails(
      Job.fromRow(listing),
      description: job['description'] ?? '',
      salaryPeriod: job['salary_period'],
      minimumYears: job['minimum_experience'],
      maximumYears: job['maximum_experience'],
      matchedOn: textList(job['classification_reasons']),
      sources: textList([for (final r in refs) r['sources']?['name']]),
    );
  }

  @override
  Future<void> setSaved(String id, bool saved) async {
    if (saved) {
      await client.from('saved_jobs').upsert({'job_id': id, 'user_id': _user});
    } else {
      await client.from('saved_jobs').delete().eq('job_id', id);
    }
    _changes.add(JobChange(id, (job) => job.withSaved(saved)));
  }

  @override
  Future<void> setApplication(String id, Application? application) async {
    if (application == null) {
      await client.from('applications').delete().eq('job_id', id);
    } else {
      await client.from('applications').upsert({
        'job_id': id,
        'user_id': _user,
        'application_status': application.stage.code,
        'notes': application.notes,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'applied_at': application.appliedAt?.toUtc().toIso8601String(),
      });
    }
    _changes.add(JobChange(id, (job) => job.withApplication(application)));
  }

  @override
  Future<List<Job>> closing() async {
    final rows = await client
        .from('listings')
        .select()
        .inFilter('status', ['ACTIVE', 'UNVERIFIED', 'POSSIBLY_EXPIRED'])
        .gt('expires_at', _now)
        .or(
          'application_status.in.(${Stage.toApply.codes.join(',')}),'
          'and(saved.is.true,application_status.is.null)',
        )
        .order('expires_at', ascending: true)
        .order('id')
        // iOS keeps at most 64 scheduled notifications.
        .limit(50);
    return rows.map(Job.fromRow).toList();
  }

  @override
  Future<List<AwaitingReply>> awaitingReply() async {
    // Read from applications, because closed listings can be hidden.
    final rows = await client
        .from('applications')
        .select('job_id,applied_at,jobs(title,companies(name))')
        .eq('application_status', Stage.applied.code)
        .not('applied_at', 'is', null)
        .order('applied_at', ascending: false)
        .limit(50);
    return [
      for (final r in rows)
        AwaitingReply(
          r['job_id'],
          DateTime.parse(r['applied_at']),
          title: r['jobs']?['title'],
          company: r['jobs']?['companies']?['name'],
        ),
    ];
  }

  @override
  Future<List<Job>> alertable() async {
    final rows = await client
        .from('listings')
        .select(
          'id,title,company,category,location,work_mode,experience_level,employment_type',
        )
        .eq('status', 'ACTIVE')
        .limit(1000);
    return rows.map(Job.fromRow).toList();
  }

  @override
  Future<List<Job>> sample() async {
    final rows = await client
        .from('listings')
        .select(
          'id,title,skills,company,experience_level,work_mode,location,employment_type',
        )
        .eq('status', 'ACTIVE')
        .order('discovered_at', ascending: false)
        .order('id')
        .limit(100);
    return rows.map(Job.fromRow).toList();
  }

  String get _now => DateTime.now().toUtc().toIso8601String();
  String get _user => client.auth.currentUser!.id;
}
