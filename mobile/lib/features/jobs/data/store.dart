import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/jobs.dart';
import '../domain/source_health.dart';

class Store implements Jobs {
  final SupabaseClient client;
  Store(this.client);
  @override
  Future<List<RowData>> page(Search search, int start) async {
    var query = client.from('listings').select();
    if (search.tab == 2) query = query.eq('saved', true);
    if (search.tab == 3) query = query.not('application_status', 'is', null);
    if (search.tab < 2 && !search.fields.containsKey('status')) {
      query = query.eq('status', 'ACTIVE');
    }
    if (search.text.isNotEmpty) {
      query = query.ilike('search_text', '%${search.text}%');
    }
    for (final e in search.fields.entries) {
      if (!filters.containsKey(e.key)) throw const FormatException();
      query = switch (e.key) {
        'category'
            when inboxCategories.containsKey(e.value) && e.value.isNotEmpty =>
          query.inFilter('category', [e.value, 'BOTH']),
        'salary_min' => query.gte(e.key, num.parse(e.value)),
        'posted_at' || 'discovered_at' => query.gte(
          e.key,
          DateTime.parse(e.value).toUtc().toIso8601String(),
        ),
        'skills' => query.contains('skills', [e.value]),
        _ => query.ilike(e.key, '%${e.value}%'),
      };
    }
    return await query
        .order(search.sort, ascending: search.sort == 'priority')
        .order('discovered_at', ascending: false)
        .order('id')
        .range(start, start + pageSize - 1);
  }

  @override
  Future<RowData> details(String id) async {
    final a = await client.from('listings').select().eq('id', id).single();
    final b = await client.from('jobs').select().eq('id', id).single();
    final refs = await client
        .from('job_sources')
        .select('sources(name)')
        .eq('job_id', id);
    return {
      ...a,
      ...b,
      'sources': refs.map((e) => e['sources']['name']).join(', '),
    };
  }

  @override
  Future<void> bookmark(String id, bool save) async {
    if (save) {
      await client.from('saved_jobs').upsert({
        'job_id': id,
        'user_id': client.auth.currentUser!.id,
      });
    } else {
      await client.from('saved_jobs').delete().eq('job_id', id);
    }
  }

  @override
  Future<void> track(
    String id,
    String stage,
    String notes,
    String? applied,
  ) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await client.from('applications').upsert({
      'job_id': id,
      'user_id': client.auth.currentUser!.id,
      'application_status': stage,
      'notes': notes,
      'updated_at': now,
      'applied_at': applied ?? (stage == 'APPLIED' ? now : null),
    });
  }

  Future<List<RowData>> sample() => client
      .from('listings')
      .select(
        'skills,company,experience_level,work_mode,location,employment_type',
      )
      .eq('status', 'ACTIVE')
      .order('discovered_at', ascending: false)
      .order('id')
      .limit(100);

  Future<List<RowData>> sources() => client
      .from('sources')
      .select(
        'name,enabled,source_type,collection_interval,compliance_status,last_attempt_at,last_success_at,consecutive_failures,job_count',
      )
      .order('enabled', ascending: false)
      .order('name');
  Future<RowData> overview() async {
    final metrics = await client.from('overview').select().single();
    final all = await sources();
    final enabled = all.where((r) => r['enabled'] == true);
    final now = DateTime.now();
    final times =
        enabled.map((r) => r['last_success_at']).whereType<String>().toList()
          ..sort();
    return {
      ...metrics,
      'monitored': enabled.length,
      'attention': enabled.where((r) => r.healthAt(now).needsAttention).length,
      'sync': times.lastOrNull,
    };
  }

  Future<bool> isOwner() => client.rpc<bool>('is_feed_owner');
  Future<List<RowData>> pendingAccounts() =>
      client.rpc<List<RowData>>('pending_accounts');
  Future<bool> approve(String id, String email) => client.rpc<bool>(
    'approve_account',
    params: {'account_id': id, 'verified_email': email},
  );
  Future<void> changePassword(String current, String next) async {
    await client.auth.updateUser(
      UserAttributes(currentPassword: current, password: next),
    );
  }

  Future<RowData> preferences() async =>
      await client.from('user_preferences').select().maybeSingle() ?? {};
  Future<void> update(RowData values) async {
    await client.from('user_preferences').upsert({
      ...values,
      'user_id': client.auth.currentUser!.id,
    });
  }
}
