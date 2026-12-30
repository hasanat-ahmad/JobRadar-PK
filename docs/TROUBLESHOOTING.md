# Troubleshooting
| Symptom | Check |
|---|---|
| Setup page stays open | Use your own 20-character hosted project URL without a trailing slash and the sb_publishable_ key. Check platform secure storage. |
| Signed in but no data loads | Check that the account is confirmed in Supabase Auth, all migrations are applied and the project is not paused. Sign out and retry. |
| Confirmation or reset email missing | Check spam. Built-in Supabase email reaches only project team members. Others need SMTP or Google sign-in. |
| Reset link does not open the app | Open it on the phone where you requested it. Check that the redirect `pk.jobradar.jobradar://auth/callback` is allowed. Links expire after an hour. |
| No jobs | Run sync, check filters and sources. Zero matches is normal. Check whether Free paused the database. |
| Source stale | Check last successful attempt against the source interval. The dashboard allows the configured interval plus 135 minutes for the next worker slot and scheduling delays. A failed attempt appears immediately. Inspect source_run_logs before retrying. |
| SECURITY_REJECTION | Review URL, DNS, TLS, redirect and encoding. Never bypass verification. |
| NETWORK_ERROR | Check connectivity and DNS. The worker makes up to three attempts to establish a transiently unavailable connection. It never replays a write. |
| AUTHENTICATION_ERROR or DATABASE_ERROR | Check login role, certificate path, permissions and migrations. Check the stage and finish time in the private schedule.json before retrying. |
| QUOTA_EXCEEDED | Check monthly EGRESS_MB, pg_database_size and request limits. Keep the limits enabled. |
| Alerts absent | Check that Settings shows current jobs matching your choices; most listings say Pakistan, not a city. Default APK disables push. Confirm client defines, permission, saved preference, active device and an event created after opt-in. Check UTC daily delivery and sender status. |
| Closing reminder absent | Allow notifications for JobRadar in the phone settings and check Settings → Remind me before jobs close. The job needs a closing date at least a day away and must be saved or To apply. Open the app once after a force stop. |
| Runner skipped | Private main branch, RADAR_ENABLED, default branch schedule and an online ARM64 macOS runner are required. |
| APK update rejected | Verify signer matches the installed app, which may use the debug key, and build version has not decreased. Preserve the original key. |
| Local tests cannot start Postgres | Use a normal non-root shell with PostgreSQL server tools and access to local shared memory. |
