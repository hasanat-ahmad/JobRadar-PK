# Operations
Daily, review source failures and last success in Settings. Update EGRESS_MB from the dashboard before running. Stop workers if the project could approach a quota, and investigate failed jobs. Never turn on billing. Review actual usage and runner costs every month, including changes to provider terms. Disable any source whose access rules are unclear.

```sql
select name,enabled,last_attempt_at,last_success_at,consecutive_failures,job_count from public.sources order by name;
select started_at,status,sources_failed,jobs_inserted,completed_at-started_at as elapsed from public.scrape_runs order by started_at desc limit 20;
select delivery_status,count(*) from public.notification_events group by delivery_status;
select pg_database_size(current_database());
```

Use a private encrypted volume for backups. Preserve the Android keystore and password file separately from the code. Before migrations, stop schedules and use a trusted TLS psql environment with pg_dump in custom format for public and radar. Keep dumps encrypted and access restricted. Do not back up provider data beyond permitted retention. Prefer a private export of preferences, applications and saved references with minimal job identifiers. Supabase managed Auth identities and API keys require separate recovery. Never restore over the live project as a test.

For recovery create a separate Free project within allowance or isolated PostgreSQL. Reapply migrations in order, reprovision the personal Auth account, reauthorize its UUID and reingest jobs. Reconcile restored private rows to the new user ID and canonical source IDs in a transaction. Skip unavailable jobs. Do not restore device tokens or replay the outbox. Re-register devices, validate ownership, test the app, then restart schedules. If the Android key is lost, a new key requires reinstalling the app.

Review dependency advisories before updating locks. Run the full suite and the Android and iOS builds after changes. Pause an unhealthy worker by setting RADAR_ENABLED=false, disabling local schedules and revoking the worker login if necessary. Remove membership for immediate RLS denial after device loss.
