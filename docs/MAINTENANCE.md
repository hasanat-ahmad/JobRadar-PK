# Operations
Daily, review source failures and last success in Settings. Update EGRESS_MB from the dashboard before running. Stop workers if the project could approach a quota, and investigate failed jobs. Never turn on billing. Review actual usage and runner costs every month, including changes to provider terms. Disable any source whose access rules are unclear.

```sql
select name,enabled,last_attempt_at,last_success_at,consecutive_failures,job_count from public.sources order by name;
select started_at,status,sources_failed,jobs_inserted,completed_at-started_at as elapsed from public.scrape_runs order by started_at desc limit 20;
select delivery_status,count(*) from public.notification_events group by delivery_status;
select pg_database_size(current_database());
```

Use a private encrypted volume for backups. Preserve the Android keystore and password file separately from the code. Before migrations, stop schedules and use a trusted TLS psql environment with pg_dump in custom format for public and radar. Keep dumps encrypted and access restricted. Do not back up provider data beyond permitted retention. Prefer a private export of preferences, applications and saved references with minimal job identifiers. Supabase managed Auth identities and API keys require separate recovery. Never restore over the live project as a test.

For recovery create a separate Free project within allowance or isolated PostgreSQL. Reapply migrations in order, register and confirm the personal account again, and reingest jobs. Reconcile restored private rows to the new user ID and canonical source IDs in a transaction. Skip unavailable jobs. Do not restore device tokens or replay the outbox. Re-register devices, validate ownership, test the app, then restart schedules. If the Android key is lost, a new key requires reinstalling the app.

Review dependency advisories before updating locks. Run the full suite and the Android and iOS builds after changes. Pause an unhealthy worker by setting RADAR_ENABLED=false, disabling local schedules and revoking the worker login if necessary. After losing a device, change the password and revoke the account's sessions. Deleting the user in Supabase Auth ends access at once but also deletes its private records.

## Private Mac worker
Run these commands as the signed-in operator. The two-hour timer pauses when the Mac is unavailable. An owner-only advisory file lock prevents overlapping scheduler invocations from consuming quota twice. The first command shows the last exit code. The second command shows the last run state and monthly slot count.

```sh
worker_root="$HOME/Library/Application Support/JobRadar PK"
launchctl print "gui/$(id -u)/pk.jobradar.collect"
cat "$worker_root/private/schedule.json"
tail "$worker_root/private/sync.log"
tail "$worker_root/private/errors.log"
```

To trigger a due-source check, run `launchctl kickstart "gui/$(id -u)/pk.jobradar.collect"`. To pause until login, run `launchctl bootout "gui/$(id -u)/pk.jobradar.collect"`. Restore with `launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/pk.jobradar.collect.plist"`. For a persistent pause, use launchctl disable on that service and boot it out. Use launchctl enable before restoring.

To renew a revoked Google session, sign in interactively on the Mac with the project owner. Do not paste credentials into chat or Git.

```sh
export CLOUDSDK_CONFIG="$worker_root/google-config"
"$worker_root/google-cloud-sdk/bin/gcloud" auth login
```

The machine's application support directory contains restricted credentials. Never archive it into a repository or share its contents. The release signing files are independent. Keep the generated personal app login in a password manager.
