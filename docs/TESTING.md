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
| Combined worker statement coverage | 84.58%, enforced minimum 80% |
| Flutter format, analysis, tests | Clean, 7 passed |
| Gitleaks and Actionlint | Clean for scanned working tree and seven workflows |
| OSV and pip-audit | Clean after raising minimum Python and Soup Sieve versions |
| Android | Built signed 53.9 MB APK, signature validated. Emulator install and cold launch were tested on the earlier build |
| Mobile-only targets | CI checks Android and iOS directories and rejects desktop and web runners. SQL tests reject desktop, web and unspecified device platforms. |

Use LIVE_CHECK=1 scripts/db-test.sh only during an approved API check. The optional live test expects at least one match and all endpoints available. On the recorded run all four requests succeeded and 26 jobs persisted. Test users were synthetic and FCM was mocked. The integration test includes duplicate ingest, preference events, the sender limit, private notes, a second user's access, unauthorized writes, deletion and revocation. The offline suite also checks failure isolation, mixed DNS, peer mismatch, redirects, compression, sizes, retries, expiry, 304s, SQL input as data, links and application tracking. Coverage is not an assurance of security.

Use bash scripts/smoke-apk.sh with an installed Medium_Phone_API_36.1 AVD, or pass an AVD name. This starts a temporary headless emulator on port 5682. Ensure that port is free. It does not use a physical phone. The verified APK SHA-256 is 1807310c5007ccbc9e20119216e6f08b6fa3de8c5b8b86f29259ea75d967597c. Rebuilding changes the digest. Signer SHA-256 is caa1a8d23f1c049d7e605ebd59d4cbabaff80acc6b55ada5e850a6fbf0c35d46.

Before production, check real Supabase Auth and PostgREST, token refresh and revocation on a disposable account, actual external Apply handling, real FCM and the private scheduled runner. Test any newly approved source separately. Android and Apple native dependencies are not comprehensively audited by the Python and Dart scans.
