# Troubleshooting
| Symptom | Check |
|---|---|
| Setup page stays open | Use your own 20-character hosted project URL without a trailing slash and the sb_publishable_ key. Check platform secure storage. |
| Access not verified | Confirm the email account, exact UUID in radar.members, all migrations and project availability. Sign out and retry. |
| No jobs | Run sync, check filters and sources. Zero matches is normal. Check whether Free paused the database. |
| Source stale | Check last successful attempt against the source interval. The UI conservatively flags gaps over six hours, including the daily source. Inspect source_run_logs before retrying. |
| SECURITY_REJECTION | Review URL, DNS, TLS, redirect and encoding. Never bypass verification. |
| DATABASE_ERROR or QUOTA_EXCEEDED | Check CA path, session connection, login role, monthly EGRESS_MB, pg_database_size and request limits. |
| Alerts absent | Default APK disables push. Confirm client defines, permission, saved preference, active device and an event created after opt-in. Check UTC daily delivery and sender status. |
| Runner skipped | Private main branch, RADAR_ENABLED, default branch schedule and an online ARM64 macOS runner are required. |
| APK update rejected | Verify signer matches the original and build version has not decreased. Preserve the original key. |
| Local tests cannot start Postgres | Use a normal non-root shell with PostgreSQL server tools and access to local shared memory. |
