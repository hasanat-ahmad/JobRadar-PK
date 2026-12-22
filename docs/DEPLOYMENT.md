# Private deployment guide
The existing personal deployment already has migrations 001–006, registration with restricted feed membership, an authorized account, enforced database TLS, Android registration and a two-hour LaunchAgent. Do not reapply the initial setup to this project. These instructions also cover fresh deployments. Keep all credentials, APK files and operational configuration out of Git. Stop if any step requires billing.

## Current private installation
Open the configured APK, sign in with the separate JobRadar login, and select Settings to opt in to new job alerts. Grant Android notification permission and save preferences. Only new matching listings are eligible. The default build without private client defines still has push disabled.

The worker is installed separately under `~/Library/Application Support/JobRadar PK`. Its code and locked Python environment are independent of this checkout. Deploy reviewed changes explicitly. The per-user agent `pk.jobradar.collect` runs when loaded and every 7,200 seconds while logged in, subject to sleep and connectivity. It reserves 4 MB of database egress per invocation in addition to the configured reserve. The first daily run expands the registry. Every sync checks deadlines and pruning. Inspect the private status file and logs with the commands in MAINTENANCE.md.

The active installation uses short-lived IAM tokens. Its dedicated service account has only `cloudmessaging.messages.create`. The operator's Google account has `iam.serviceAccounts.getAccessToken` on that service account. The private worker calls the local Google CLI, obtains a ten-minute token, and passes it only to the push process through stdin. No service account key is required. The local Google CLI session remains sensitive and may need renewal. The optional service-account-file setup below is only for other approved environments. Never disable an organization key restriction.

## Supabase
1. Create a dedicated Free project without payment information. Use its SQL editor to apply every file in supabase/migrations once in order. Never apply supabase/tests. Confirm public is exposed to the Data API and radar is private. Review the grants and run scripts/check.sh locally first.
2. In [Auth configuration](https://supabase.com/docs/guides/auth/general-configuration) enable signup with email confirmation and at least 12 password characters. Disable anonymous sign-ins and require the current password for password changes. Add the exact redirect `pk.jobradar.jobradar://auth/callback`. Register the owner, confirm the account and approve only the confirmed UUID. New accounts have no feed access by default.

```sql
insert into radar.members(user_id) values ('<confirmed-auth-user-uuid>');
insert into radar.owners(user_id) values ('<confirmed-auth-user-uuid>');
create role jobradar_collect login noinherit;
create role jobradar_notify login noinherit;
grant radar_ingest to jobradar_collect;
grant radar_push to jobradar_notify;
```

3. Set separate strong role passwords through an administrative TLS psql connection using its interactive password prompts. Use a session connection, never transaction pooling. If custom roles or grants are unavailable, keep workers disabled and use the local tests. Do not substitute postgres or a service-role key.

```text
\password jobradar_collect
\password jobradar_notify
```

4. Copy the Supabase database connection details for each role. Use a verified root certificate from the project connection settings via PGSSLROOTCERT, direct host or compatible session pooler and port 5432. Percent-encode URL components. The worker enforces verify-full. Keep the URL in your local secret manager or a mode 600 ignored .env file. Shell scripts expect exported variables, they do not load files automatically. Never paste secrets into shell history. The following illustrates variable names only.

```text
DATABASE_URL=postgresql://jobradar_collect:<encoded-password>@db.<project-ref>.supabase.co:5432/postgres
PGSSLROOTCERT=/absolute/path/to/root.crt
EGRESS_MB=<current numeric monthly egress in MB>
```

5. Run uv sync --locked --directory worker, scripts/run.sh sync, then scripts/run.sh discover. Inspect public.scrape_runs and public.source_run_logs in SQL editor. Verify an active listing in public.jobs. The empty feed is valid when no jobs match.
6. Open JobRadar PK. Enter the project's HTTPS URL and public sb_publishable_ key from the API settings on first launch or compile with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY via --dart-define-from-file using a dedicated client-only ignored JSON file. Never pass .env or a service account file into Flutter. Use a 20-character project reference. Sign in with your confirmed personal account. For a wrong project clear app data and reconfigure. Use administrator-assisted password recovery. The app accepts PKCE authorization codes only on its dedicated callback.
7. Before relying on it, verify sign-in, cold restart, logout, failed login, a bookmark, a note, expiry and membership revocation on a test account. Delete account permanently removes the Auth identity and cascades private records. Check hosted role privileges in a disposable test project first.

## Android
Use the existing local release APK or regenerate it. scripts/key.sh only creates a new key when no key exists. Back up both signing files privately. A replacement key cannot upgrade the existing install.

```sh
# Fresh checkout only
bash scripts/key.sh
cd mobile
flutter pub get --enforce-lockfile
flutter build apk --release
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Use apksigner from Android SDK build-tools and adb from platform-tools. Alternatively transfer privately, verify SHA-256, temporarily grant installation permission to the chosen file manager and revoke it after installation. No store required. Never publish an unsigned build. The package is pk.jobradar.jobradar.

## iOS
The Flutter client targets Android and iOS only. Use Xcode on a Mac to open mobile/ios/Runner.xcworkspace and select an iPhone or iPad destination. Mac Catalyst, iOS apps on Mac and headset compatibility are disabled. For iOS use the generated Runner workspace and a personal development team, unique bundle ID and matching Keychain capabilities. Personal provisioning can expire and require rebuilding. iOS signing and push have not been verified. No store distribution or paid membership assumed.

## Scheduled operation
The app works with manual sync. For a local schedule run scripts/run.sh sync every two hours on a trusted machine and discover and expire daily through your scheduler. Supply the collection login, current dashboard value and trusted CA to each job through a secure environment. Do not put secrets in a crontab. One example on macOS is a private launchd user agent using an absolute path to an operator-owned wrapper that exports values from a password manager and invokes scripts/run.sh. Use StartInterval 7200 for sync and 86400 for daily maintenance. Sleep and power-off interrupt execution.

For GitHub use a private project and protected main branch only after reviewing usage and approving external deployment. Use a dedicated disposable self-hosted macOS ARM64 runner with uv, Flutter, Android tooling, PostgreSQL tools, Python, and the pinned security tools on PATH. scripts/scanners.sh downloads verified binaries into .local on Apple Silicon. Install them outside the checkout for CI. Do not use the development directory as a runner workspace. Checkout cleans ignored files. Configure PGSSLROOTCERT on the runner. Set Actions secret INGEST_DATABASE_URL and variable EGRESS_MB. Set RADAR_ENABLED to true only after checks. Dispatch collect_jobs manually, inspect the aggregate summary then monitor the default schedule. For android_build provide $HOME/.jobradar/key.properties on the runner with absolute storeFile outside the checkout. Use an isolated signing runner with no exposure to untrusted jobs. No artifacts are uploaded. Disable RADAR_ENABLED to stop. No PR triggers are configured.

## Optional Android notifications
Create a Spark project and register the package above. Enable [FCM HTTP v1](https://firebase.google.com/docs/cloud-messaging/send/v1-api). Use a dedicated service account with only messaging send privileges. Store its JSON on the trusted sender outside the repository with mode 600. Set GOOGLE_APPLICATION_CREDENTIALS to its absolute path, FCM_PROJECT to project ID and DATABASE_URL to the jobradar_notify session URL. For Actions use PUSH_DATABASE_URL as a secret and FCM_CREDENTIAL_FILE, FCM_PROJECT and FCM_ENABLED=true as variables. Restrict key access to the sender.
Build the client with --dart-define-from-file using an ignored client.private.json containing only FCM_ENABLED=true, FIREBASE_API_KEY, FIREBASE_APP_ID, FIREBASE_SENDER and FIREBASE_PROJECT from Android app settings. Restrict the public API key to the package and signing certificate where supported. The default APK has push disabled. On the phone allow notifications, select preferences and save. After a new job matches, run scripts/run.sh push. Confirm the event status, foreground snackbar, background system notification and job navigation. FCM acceptance does not guarantee display. A notification contains generic text and job UUID only. Never use a real account deletion as a smoke test.

## Owner-assisted password recovery
Use a trusted interactive terminal on the provisioned Mac. From the repository root run `worker/.venv/bin/python scripts/recovery.py`. Confirm the project reference. The script requires the signed-in Supabase CLI in .local/admin and the private client configuration. It prompts for the verified email and requests a recovery code without sending email. Keep the code private. Avoid recording terminal output.

On the phone choose **Forgot password?**, enter the owner email, the one-time code and the new password twice. Sign in again after success. Keep the new password in a password manager. The app never receives administrative credentials. The application and operator tools need no saved login file.

## Approvals and Google
1. On the pending screen copy the account ID. Verify the person separately. As the owner, open **Settings → Access requests**, match the verified email and account ID with the applicant, then select **Review request → Grant access**. For the terminal fallback on the provisioned Mac, run `worker/.venv/bin/python scripts/approve.py`. Check the verified email and re-enter it to grant membership. The tool requires the project CLI and ignored client configuration. No app role can insert memberships. Use **Check access** on the phone.
2. Keep feed data private and respect the personal-use terms of providers. Do not distribute listings to other parties. In the [Supabase mail guide](https://supabase.com/docs/guides/auth/auth-smtp), review the default team-recipient restriction. For other recipients configure a permitted no-cost SMTP service with rate limits before relying on email signup. Keep email confirmation enabled.
3. Follow [Google OAuth setup](https://supabase.com/docs/guides/auth/social-login/auth-google). Register a Web client with the exact Supabase callback `https://<project-ref>.supabase.co/auth/v1/callback`. Enter its credentials only in Supabase Auth providers. Enable Google. No client secret belongs in Flutter. The app checks the provider status before opening the browser. Complete the consent flow on the same phone. The same private membership check applies after sign-in.
