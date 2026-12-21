# Verification record · 2026-12-22
Run from repository root after the locked installs in README.

```sh
scripts/check.sh
(cd mobile && dart format --output=none --set-exit-if-changed lib test && flutter analyze --no-pub && flutter test --no-pub)
bash scripts/scanners.sh
scripts/security.sh
```

The scanner installer targets Apple Silicon and checks official release SHA-256 digests. OSV and pip-audit need Internet access. The normal worker test suite is offline. scripts/db-test.sh initializes a disposable PostgreSQL database on a private Unix socket, defines minimal auth fixtures, applies migrations, tests ordinary and restricted roles and removes the temporary cluster. No live database credentials are required. Never run test SQL in a real project. PostgreSQL needs shared memory and an unprivileged OS user.

| Check | Local result |
|---|---|
| Ruff, Mypy, Bandit medium and above | Passed, two reviewed low Bandit warnings |
| Pytest | 53 unit and 3 PostgreSQL tests passed plus SQL role assertions |
| Combined worker statement coverage | 83.73% after keyless sender support, enforced minimum 80% |
| Flutter format, analysis, tests | Clean, 7 passed |
| Gitleaks and Actionlint | Clean for scanned working tree and seven workflows |
| OSV and pip-audit | Clean after raising minimum Python and Soup Sieve versions |
| Android | Built signed 54.3 MB Firebase-configured APK, signature validated. Connected APK cold-launched to email and password fields on the emulator |
| Mobile-only targets | CI checks Android and iOS directories and rejects desktop and web runners. SQL tests reject desktop, web and unspecified device platforms. |

Use LIVE_CHECK=1 scripts/db-test.sh only during an approved API check. The optional live test expects at least one match and all endpoints available. On the recorded run all four requests succeeded and 26 jobs persisted. Test users were synthetic and FCM was mocked. The integration test includes duplicate ingest, preference events, the sender limit, private notes, a second user's access, unauthorized writes, deletion and revocation. The offline suite also checks failure isolation, mixed DNS, peer mismatch, redirects, compression, sizes, retries, expiry, 304s, SQL input as data, links and application tracking. Coverage is not an assurance of security.

Use bash scripts/smoke-apk.sh with an installed Medium_Phone_API_36.1 AVD, or pass an AVD name. This starts a temporary headless emulator on port 5682. Ensure that port is free. It does not use a physical phone. The verified APK SHA-256 is b5ba2e49c5651ea58bc112dd6250592f1a01551d01ba6a8f3550a24f53d5811f. Rebuilding changes the digest. Signer SHA-256 is caa1a8d23f1c049d7e605ebd59d4cbabaff80acc6b55ada5e850a6fbf0c35d46.

Hosted verification passed for sign-in, token refresh, logout, personal account membership, anonymous denial, restricted fields, overview, job details, attribution and pagination. The private runner completed sync, discovery and an empty outbox check. FCM returned HTTP 200 in validation-only mode. Three additional scheduler tests cover quota accounting, file permissions and private token handoff. Before production, check physical device registration and delivery, session revocation, real Apply navigation and long-running scheduling. Test any newly approved source separately. Android and Apple native dependencies are not comprehensively audited by the Python and Dart scans.
