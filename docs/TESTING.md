# Verification record · 2026-12-22
Run from repository root after the locked installs in README.

```sh
scripts/check.sh
(cd mobile && dart format --output=none --set-exit-if-changed lib test && flutter analyze --no-pub && flutter test --no-pub)
bash scripts/scanners.sh
scripts/security.sh
# After resolving Android and iOS dependencies on the build Mac
scripts/native-scan.sh
```

The scanner installer targets Apple Silicon and checks official release SHA-256 digests. OSV and pip-audit need Internet access. The normal worker test suite is offline. scripts/db-test.sh initializes a disposable PostgreSQL database on a private Unix socket, defines minimal auth fixtures, applies migrations, tests ordinary and restricted roles and removes the temporary cluster. No live database credentials are required. Never run test SQL in a real project. PostgreSQL needs shared memory and an unprivileged OS user.

| Check | Local result |
|---|---|
| Ruff, Mypy, Bandit medium and above | Passed, two reviewed low Bandit warnings |
| Pytest | 67 unit, 4 scheduler, 3 operator and 4 PostgreSQL tests passed plus SQL role assertions |
| Combined worker statement coverage | 85.30%, enforced minimum 80% |
| Flutter format, analysis, tests | Clean, 25 passed |
| Gitleaks and Actionlint | Clean for scanned working tree and seven workflows |
| OSV and pip-audit | Clean after raising minimum Python and Soup Sieve versions |
| Android | Built signed 1.4.0+6 Firebase-configured APK, signature validated. Installed via USB on a physical Pixel 7a running Android 17 and verified sign-in and recovery controls |
| iOS | 1.1.0 debug build restored a session and displayed live listings on iPhone 17 Pro Max simulator, iOS 26.1. Physical signing and device launch pending. |
| Native OSV scan | No findings across 121 Android release dependencies and 13 Swift packages |
| Mobile-only targets | CI checks Android and iOS directories and rejects desktop and web runners. SQL tests reject desktop, web and unspecified device platforms. |

Use LIVE_CHECK=1 scripts/db-test.sh only during an approved API check. The optional live test expects at least one match and all endpoints available. On the recorded run all four requests succeeded and 26 jobs persisted. Test users were synthetic and FCM was mocked. The integration test includes duplicate ingest, preference events, the sender limit, private notes, a second user's access, unauthorized writes, deletion and revocation. The offline suite also checks failure isolation, mixed DNS, peer mismatch, redirects, compression, sizes, retries, expiry, 304s, SQL input as data, links and application tracking. Coverage is not an assurance of security.

Use `EXPECT_CONNECTED=1 bash scripts/smoke-apk.sh` for a configured release with an installed Medium_Phone_API_36.1 AVD, or pass an AVD name. This starts a temporary headless emulator on port 5682. Ensure that port is free. It does not use a physical phone. The verified APK SHA-256 is e417f65958eb8aca7c07dfea7d05c8c06a5d76e3bf48455ed30413358a3a3a6f. Rebuilding changes the digest. Signer SHA-256 is caa1a8d23f1c049d7e605ebd59d4cbabaff80acc6b55ada5e850a6fbf0c35d46.

Hosted verification passed for sign-in, token refresh, logout, personal account membership, anonymous denial, restricted fields, overview, job details, attribution and pagination. The private runner completed sync, discovery and an empty outbox check. FCM returned HTTP 200 in validation-only mode. An earlier installed worker run collected three due feeds without failures, inserted one job and updated 26. Hosted pagination returned 20 and 7 listings. Scheduler tests cover quota accounting, file permissions, failure reporting and private token handoff. Before production, check physical device registration and delivery, session revocation, real Apply navigation and long-running scheduling. Test any newly approved source separately. The native scan exports the Gradle release runtime graph to a temporary lockfile and checks the resolved Swift package versions. It cannot rule out vulnerabilities in bundled binaries or unreported issues.

## Inbox checks
The Flutter tests exercise search and category changes, the overview sheet, password visibility and relative times. Long titles and source links are included at 360 and 440 logical pixels. During iOS simulator verification the configured app restored the existing session and returned 27 active jobs, including 10 Mobile and 17 AI/ML. Counts vary with the current feed. No live bookmarks or applications were changed.

The sections below are dated records. Owner approval and operator recovery were removed in 1.6.0.

## Android 1.2
The expanded worker completed four due queries without failures. It inserted 11 listings and recorded 32 updates, including overlaps. Authenticated pagination returned 20 and 18 distinct IDs. There were 20 mobile and 21 AI/ML matches among 38 listings. Roles in both categories count in both tabs.

Offline tests cover résumé input clearing, word boundaries, repeated skills, recovery validation, unexpected recovery users, delayed notification callbacks, source retry capacity and redacted diagnostics. Recovery tests use synthetic data. No live password reset or account deletion was performed.

## Android 1.3
Verified email signup is enabled, automatic confirmation is disabled, and a verified member exists. On the connected Pixel 7a the signed update launched, switched between signup and sign-in, and handled a disabled Google provider with an in-app message. Android resolved the exact callback to MainActivity. The isolated SQL suite verifies denied access, no self-approval, approval and separation of private preferences. Live email delivery, OAuth consent, authenticated navigation and FCM delivery on the Pixel remain unverified.

## Android 1.4
The physical Pixel 7a signed in on 1.3, displayed the live feed and opened Job insights. The signed update restored the session on 1.4. The owner opened Access requests, verified the empty list and opened Change password without submitting changes. The hosted API confirmed owner access, zero pending requests and 38 distinct listings. Local SQL checked owner-only access, no promotion, ineligible and changed identities, duplicate approval and isolated membership. Flutter tests cover owner visibility, confirmation, cancellation and password validation. No real applicant was approved and the live password was unchanged.
With a real job on the Pixel, synthetic skill text produced a local score and the input was cleared. The test returned to the feed without a bookmark or application mutation.

## Collection and notification hardening
In a clean cloud clone with the locked worker environment: 104 worker tests (excluding the isolated PostgreSQL suite), 9 operator/scheduler tests, Ruff and Mypy passed. Bandit reported no medium or high findings; the additional low XML import finding is serialization only, and parsing still uses defusedxml. Four additional permitted live queries could not resolve the provider host from this environment; real responses, PostgreSQL role tests, Flutter checks, and wireless Pixel verification remain pending. No production settings or credentials were changed.

## Paper redesign
On 2026-12-23, 47 Flutter tests, 104 worker unit tests, 6 scheduler tests, 5 PostgreSQL tests and the SQL role assertions passed locally. Flutter tests cover in-place updates, pagination, stage filters, tracking, stored preference values and the queries sent to the server. Layout checks run at 320, 360 and 1024 logical pixels, including text at twice the normal size. The screens were reviewed as rendered images with sample data in both themes, not on a phone.

## Closing reminders
On 2026-12-29, 62 Flutter tests passed. They cover closing labels, reminder times, no second reminder for a job, following saves and stages, offline starts, sign-out, permission and the Settings switch. A release build with sample jobs ran on an Android 16 emulator under a separate application ID. Reminders were delivered with the app killed and after a restart, combined when two jobs shared a day, and opened the right page from a cold start. With an hour-long window, Android delivered at the end of it when the clock was moved. The iOS app compiles; delivery on iOS and on the Pixel 7a was not tested.

## Icon, follow-ups, match counts and worldwide roles
On 2026-12-30, 67 Flutter tests and the worker checks passed. Tests cover follow-up times, combined reminders, listings that have since closed, match counts and worldwide eligibility. The eight new searches ran live without writing to the database and returned 36 distinct jobs. The icon, notification, job rows and Settings were checked on an Android 16 emulator with sample jobs. The hosted API accepted the shape of the new queries; results for a signed-in account were not checked.
