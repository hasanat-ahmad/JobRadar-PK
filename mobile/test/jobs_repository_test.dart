import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/features/jobs/data/supabase_jobs_repository.dart';
import 'package:jobradar/features/jobs/domain/job_query.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  final seen = <Uri>[];

  setUp(() async {
    seen.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      seen.add(request.uri);
      request.response
        ..headers.contentType = ContentType.json
        ..write('[]')
        ..close();
    });
    client = SupabaseClient('http://127.0.0.1:${server.port}', 'test');
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  Future<Map<String, List<String>>> ask(JobQuery query) async {
    await SupabaseJobsRepository(client).page(query, start: 20, count: 20);
    return seen.single.queryParametersAll;
  }

  test('the main list asks for active jobs, newest first', () async {
    final q = await ask(const JobQuery(JobList.all, category: Category.ai));
    expect(q['status'], ['eq.ACTIVE']);
    expect(q['category']!.single, contains('AI_ML'));
    expect(q['category']!.single, contains('BOTH'));
    expect(q['order']!.single, startsWith('discovered_at.desc.nullslast'));
    expect(q['offset'], ['20']);
    expect(q['limit'], ['20']);
  });

  test('filters match stored values', () async {
    final q = await ask(
      const JobQuery(
        JobList.all,
        text: 'flutter',
        sort: JobSort.salary,
        filters: {
          JobFilter.skill: 'React Native',
          JobFilter.employment: 'Full',
          JobFilter.salary: '500',
          JobFilter.status: 'EXPIRED',
          JobFilter.posted: '7',
        },
      ),
    );
    expect(q['search_text'], ['ilike.%flutter%']);
    expect(q['skills']!.single, contains('React Native'));
    expect(q['employment_type'], ['ilike.%Full%']);
    expect(q['salary_min'], ['gte.500']);
    expect(q['status'], ['eq.EXPIRED']);
    expect(q['posted_at']!.single, startsWith('gte.20'));
    expect(q['order']!.single, startsWith('salary_min.desc.nullslast'));
  });

  test('closing soon leaves out dates already past', () async {
    final q = await ask(const JobQuery(JobList.saved, sort: JobSort.closing));
    expect(q['order']!.single, startsWith('expires_at.asc.nullslast'));
    expect(q['or']!.single, startsWith('(expires_at.is.null,expires_at.gt.20'));
  });

  test('reminders cover saved jobs not applied to, soonest first', () async {
    await SupabaseJobsRepository(client).closing();
    final q = seen.single.queryParametersAll;
    expect(q['or'], [
      '(application_status.in.(INTERESTED,SAVED),'
          'and(saved.is.true,application_status.is.null))',
    ]);
    expect(q['expires_at']!.single, startsWith('gt.20'));
    expect(q['order']!.single, startsWith('expires_at.asc'));
    expect(q['limit'], ['50']);
  });

  test('follow-ups come from applications at the Applied stage', () async {
    await SupabaseJobsRepository(client).awaitingReply();
    final q = seen.single.queryParametersAll;
    expect(seen.single.path, endsWith('/applications'));
    expect(q['application_status'], ['eq.APPLIED']);
    expect(q['applied_at'], ['not.is.null']);
  });

  test('To apply includes entries stored under the older name', () async {
    final q = await ask(
      const JobQuery(JobList.applied, stages: StageGroup.toApply),
    );
    expect(q['application_status']!.single, contains('INTERESTED'));
    expect(q['application_status']!.single, contains('SAVED'));
    expect(q.containsKey('status'), isFalse);
  });
}
