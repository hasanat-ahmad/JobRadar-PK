import 'package:supabase_flutter/supabase_flutter.dart';

import 'source_health.dart';

class SourcesRepository {
  final SupabaseClient client;
  const SourcesRepository(this.client);

  Future<List<JobSource>> all() async {
    final rows = await client
        .from('sources')
        .select(
          'name,enabled,collection_interval,last_attempt_at,last_success_at,consecutive_failures,job_count',
        )
        .order('enabled', ascending: false)
        .order('name');
    return rows.map(JobSource.fromRow).toList();
  }

  Future<Overview> overview() async {
    final (totals, sources) = await (
      client.from('overview').select().single(),
      all(),
    ).wait;
    return Overview.from(totals, sources, DateTime.now());
  }

  /// Hosts of approved sources, so a new source needs no app update.
  Future<List<String>> approvedHosts() async {
    final hosts = await client.rpc('approved_hosts');
    return [
      for (final h in hosts as List)
        if (h is String) h,
    ];
  }
}
