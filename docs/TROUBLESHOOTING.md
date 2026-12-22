# Troubleshooting
| Symptom | Check |
|---|---|
| Setup page stays open | Use your own 20-character hosted project URL without a trailing slash and the sb_publishable_ key. Check platform secure storage. |
| Access not verified | Confirm the email account, exact UUID in radar.members, all migrations and project availability. Sign out and retry. |
| No jobs | Run sync, check filters and sources. Zero matches is normal. Check whether Free paused the database. |
| Source stale | Check last successful attempt against the source interval. The dashboard allows the configured interval plus 135 minutes for the next worker slot and scheduling delays. A failed attempt appears immediately. Inspect source_run_logs before retrying. |
| SECURITY_REJECTION | Review URL, DNS, TLS, redirect and encoding. Never bypass verification. |
| NETWORK_ERROR | Check connectivity and DNS. The worker makes up to three attempts to establish a transiently unavailable connection. It never replays a write. |
| AUTHENTICATION_ERROR or DATABASE_ERROR | Check login role, certificate path, permissions and migrations. Check the stage and finish time in the private schedule.json before retrying. |
| QUOTA_EXCEEDED | Check monthly EGRESS_MB, pg_database_size and request limits. Keep the limits enabled. |
| Alerts absent | Default APK disables push. Confirm client defines, permission, saved preference, active device and an event created after opt-in. Check UTC daily delivery and sender status. |
| Runner skipped | Private main branch, RADAR_ENABLED, default branch schedule and an online ARM64 macOS runner are required. |
| APK update rejected | Verify signer matches the original and build version has not decreased. Preserve the original key. |
| Local tests cannot start Postgres | Use a normal non-root shell with PostgreSQL server tools and access to local shared memory. |
