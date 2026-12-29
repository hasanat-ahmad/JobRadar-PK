import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/jobs/data/supabase_jobs_repository.dart';
import '../features/jobs/domain/jobs_repository.dart';
import '../features/notifications/alarms.dart';
import '../features/settings/account_repository.dart';
import '../features/sources/sources_repository.dart';

/// Everything a signed-in screen can talk to.
class Services {
  final SupabaseClient client;
  final JobsRepository jobs;
  final SourcesRepository sources;
  final AccountRepository account;
  final Alarms alarms;
  const Services(
    this.client,
    this.jobs,
    this.sources,
    this.account,
    this.alarms,
  );

  factory Services.supabase(SupabaseClient client) => Services(
    client,
    SupabaseJobsRepository(client),
    SourcesRepository(client),
    AccountRepository(client),
    PhoneAlarms(),
  );
}
