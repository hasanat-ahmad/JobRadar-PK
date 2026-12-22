# JobRadar PK

An Android and iOS app for one user, with a private job feed for mobile engineering and AI/ML roles. A scheduled Python worker feeds Supabase PostgreSQL. Flutter signs in with Supabase Auth and reads through RLS. Push is optional. No hosted application server, paid search, subscriptions or store distribution.

**Private deployment active.** The configured Android release opens directly to sign-in. Its public client configuration is supplied at build time. A fresh build without these values opens a connection screen. Use a dedicated Free project with migrations and an authorized account. Never enter a database password or service key in the app. The collector runs on the operator's Mac, independent of the phone.

## Using Inbox

Search Home by title, company or skill. Submit with the keyboard or the magnifying glass. Choose Mobile or AI/ML to narrow the results. Roles matching both appear in either category. Counts show all active jobs before search filters. Tap the sync status for the daily totals and source health. Pull down to refresh. Discover has advanced sorting, and each underlined source credit opens the provider page.

## Accounts

Use **Sign up** to register an email and password. Confirm the address, then ask the owner for [approval](docs/DEPLOYMENT.md#approvals-and-google). Existing members can sign in directly. Google requires the hosted provider to be enabled. The app has no built-in user credentials.

In **Settings → Change password**, enter the current password and choose a different one of at least 12 characters. Store it in a password manager. The owner can review verified requests under **Settings → Access requests**. Confirm both the email and the account ID privately before granting access.

## Personal Android features

- Open a job with detected skills and tap **Compare skills**. Paste text to see matched and missing terms. The app clears the input after comparing locally.
- **Settings → Job insights** summarizes up to 100 recent active listings. Employer and location counts describe this feed only.
- **Settings → Notify on this device** requests Android permission when you save. A successful registration is confirmed after token storage. Only new matching jobs trigger alerts.
- **Forgot password?** uses an [owner-issued recovery code](docs/DEPLOYMENT.md#owner-assisted-password-recovery).

## Start here

1. Read the [access review](docs/SOURCE_COMPLIANCE.md), [limits](docs/FREE_TIER_AUDIT.md) and [release gates](docs/SECURITY.md).
2. On Apple Silicon install PostgreSQL 16 client and server tools, uv, Python 3.11.5 or newer, Flutter stable 3.50.3 with Android SDK and, for iOS development, Xcode. Make sure initdb, pg_ctl and psql are on PATH. Run as your own user.
3. From the root run the offline checks after installing locked packages.

```sh
uv sync --locked --directory worker
scripts/check.sh
(cd mobile && flutter pub get --enforce-lockfile && flutter analyze && flutter test)
```

4. Follow [deployment](docs/DEPLOYMENT.md) to connect the database, run the worker and install the Android build. The signed APK is at `mobile/build/app/outputs/flutter-apk/app-release.apk`. Desktop and web app targets are disabled. A Mac can still host the worker and build tools.
5. Use Discover to search or filter. Open a job to see its source, match reasons, dates and private application notes. An Apply action opens the source in a browser. No applications are submitted by JobRadar.

The live check found Pakistan-eligible jobs on Himalayas. It does not establish that every employer is Pakistani. Remote OK and Arbeitnow returned no matches during this sample. Company access requires independent permission. [Limitations](docs/KNOWN_LIMITATIONS.md) and [progress](docs/IMPLEMENTATION_PLAN.md) distinguish tested behavior from manual gates.

## Engineering references

[Architecture](docs/ARCHITECTURE.md) · [Schema](docs/DATABASE_SCHEMA.md) · [Collection](docs/DATA_COLLECTION.md) · [Registry](docs/SOURCE_REGISTRY.md) · [Threats](docs/THREAT_MODEL.md) · [Testing](docs/TESTING.md) · [Maintenance](docs/MAINTENANCE.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)
