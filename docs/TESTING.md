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
| Pytest | 65 unit, 4 scheduler and 3 PostgreSQL tests passed plus SQL role assertions |
| Combined worker statement coverage | 84.98%, enforced minimum 80% |
| Flutter format, analysis, tests | Clean, 14 passed |
| Gitleaks and Actionlint | Clean for scanned working tree and seven workflows |
| OSV and pip-audit | Clean after raising minimum Python and Soup Sieve versions |
| Android | Built signed 1.1.0+3 Firebase-configured APK, signature validated. Connected APK cold-launched to email and password fields on the emulator |
| iOS | 1.1.0 debug build restored a session and displayed live listings on iPhone 17 Pro Max simulator, iOS 26.1. Physical signing and device launch pending. |
| Native OSV scan | No findings across 121 Android release dependencies and 13 Swift packages |
| Mobile-only targets | CI checks Android and iOS directories and rejects desktop and web runners. SQL tests reject desktop, web and unspecified device platforms. |

Use LIVE_CHECK=1 scripts/db-test.sh only during an approved API check. The optional live test expects at least one match and all endpoints available. On the recorded run all four requests succeeded and 26 jobs persisted. Test users were synthetic and FCM was mocked. The integration test includes duplicate ingest, preference events, the sender limit, private notes, a second user's access, unauthorized writes, deletion and revocation. The offline suite also checks failure isolation, mixed DNS, peer mismatch, redirects, compression, sizes, retries, expiry, 304s, SQL input as data, links and application tracking. Coverage is not an assurance of security.

Use `EXPECT_CONNECTED=1 bash scripts/smoke-apk.sh` for a configured release with an installed Medium_Phone_API_36.1 AVD, or pass an AVD name. This starts a temporary headless emulator on port 5682. Ensure that port is free. It does not use a physical phone. The verified APK SHA-256 is 23f5333dd02eaed0c17faec1a70308811dd3938ef0bc2086258b35c991588693. Rebuilding changes the digest. Signer SHA-256 is caa1a8d23f1c049d7e605ebd59d4cbabaff80acc6b55ada5e850a6fbf0c35d46.

Hosted verification passed for sign-in, token refresh, logout, personal account membership, anonymous denial, restricted fields, overview, job details, attribution and pagination. The private runner completed sync, discovery and an empty outbox check. FCM returned HTTP 200 in validation-only mode. The latest installed worker run collected three due feeds without failures, inserted one job and updated 26. Hosted pagination returned 20 and 7 listings. Scheduler tests cover quota accounting, file permissions, failure reporting and private token handoff. Before production, check physical device registration and delivery, session revocation, real Apply navigation and long-running scheduling. Test any newly approved source separately. The native scan exports the Gradle release runtime graph to a temporary lockfile and checks the resolved Swift package versions. It cannot rule out vulnerabilities in bundled binaries or unreported issues.

## Inbox checks
The Flutter tests exercise search and category changes, the overview sheet, password visibility and relative times. Long titles and source links are included at 360 and 440 logical pixels. During iOS simulator verification the configured app restored the existing session and returned 27 active jobs, including 10 Mobile and 17 AI/ML. Counts vary with the current feed. No live bookmarks or applications were changed.
