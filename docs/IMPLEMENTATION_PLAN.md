# Implementation ledger · 2026-12-22

Checks mark locally implemented milestones. Open external acceptance gates remain below.

- [x] 0. Inspect repository/tools; audit free tiers and source compliance; create architecture, threat model, roadmap, AGENTS.md and conventions.
- [x] 1. Foundation: monorepo, Python/Flutter tooling, environment handling, Supabase migrations/Auth/RLS, CI/security.
- [x] 2. Collection engine: adapter interface, at least three verified compliant real sources if available, all three strategy abstractions, normalization/classification/deduplication, URL security, persistence and health. Demonstrate real collection before advanced UI.
- [ ] 3. Hybrid expansion: verified company registry, ATS, permitted boards, discovery, pending verification and schedules.
- [x] 4. Flutter: auth, navigation, design system, dashboard, feed, filters, details, saved jobs, applications, settings and source monitoring.
- [ ] 5. Automation: scheduled/manual workflows, expiry verification, FCM, deduplication, deep links and quotas.
- [ ] 6. Security and QA: execute tests and review authentication, RLS, network, URLs, secrets, dependencies, workflows; fix findings and regressions.
- [x] 7. Deployment/documentation: Supabase/Firebase/GitHub Secrets setup, workflow activation, APK, private installation, iOS setup, maintenance, backup/recovery and limitations.

0 · Read specification, inspected Apple Silicon tools and checked policies. Only explicit API permissions qualify. Pending company verification remains in expansion.

1 · Flutter platforms generated and both locks resolved. PostgreSQL 16 migration and basic RLS checks passed with simulated Auth. CI gates tracked in phases 5–6.
2 · Live isolated fetch 40 records, 26 matches before dedup. Fixed URL encoding rejection. One approved provider with two search queries, no claim of verified employer domicile. Persistence passed on disposable PostgreSQL.

3 · 32 offline tests passed. ATS, company, feed, manual and sitemap formats added. Pending registry only, no arbitrary domain fetch. External company approvals outstanding.

4 · Private APK signed and verified, 5 Flutter tests passed after fixing the mock client. Hosted Auth and physical device verification remain external.
5 · Seven workflows, outbox sender and optional Android push registration written. Actionlint passed. Push and scheduled runs need operator configuration.
6 · OSV identified 3 advisories for Soup Sieve on Python <3.11.5. Require patched interpreter and library. The rescan passed.
6 · 52 offline Python/PostgreSQL tests, 80.94% combined, 99% network security. Patched OSV scan and Dart analyzer clean. Android emulator installed and launched the private release. macOS signing entitlement required a certificate. The standard login Keychain build succeeded. Added two documented public feeds, rechecking all paths.
2–3 · Live run repeated with four endpoints and three providers. All succeeded. 26 inserted (16 ML, 10 mobile), all from Himalayas. No matches on the other first pages. Four official company presence links recorded, direct crawling stays pending.

## Latest verification
- [x] Phase 3 adapters, 19 pending companies, four PK evidence links, pending URL expansion and schedules.
- [ ] Enable direct employers only with documented permission. No approved general search or dynamic browser.
- [x] Phase 5 local lifecycle and conditional fetch tests, preference trigger, mock FCM delivery and seven workflow definitions.
- [x] Configure a private Mac worker and validate the FCM HTTP v1 sender.
- [ ] Measure dashboard usage and verify registration and delivery on a physical Android phone.
- [x] Phase 6 offline tests and release controls ran locally. 56 Python/Postgres tests, 84.58% combined worker coverage, 7 Flutter tests. Mypy, Ruff, Bandit threshold, Gitleaks, OSV, pip-audit, Actionlint, Flutter analysis and format passed.
- [x] Verify hosted Supabase sign-in, refresh, logout, authorized REST access and anonymous denial.
- [ ] Complete native dependency review and physical-device tests.
- [x] Phase 7 guides and private APK. The original macOS build was retired at the owner’s request. Final emulator test confirmed installation, cold launch and both setup fields.
- [x] Configured the existing Supabase and Firebase projects without enabling billing.

See [the test record](TESTING.md) and [remaining limitations](KNOWN_LIMITATIONS.md). No production readiness claim.

## Mobile-only update
- [x] Removed the macOS runner and its secure-storage overrides, disabled iOS desktop compatibility and added a CI check for the Android and iOS platform set.
- [x] Added migration 004 to restrict new device registrations and excluded legacy desktop devices from push delivery. Verified in disposable PostgreSQL.
- [x] Flutter rejected a macOS release build. The signed Android release rebuilt successfully. Seven Flutter tests and 56 Python and PostgreSQL tests passed. The iOS project file passed syntax validation. Device signing remains unverified.

## Firebase connection
- [x] Registered the Android package in the owner's existing Firebase project. Verified the SDK configuration, rebuilt the signed APK with FCM enabled and confirmed the project and app IDs in the Android binary. Local configuration remains ignored by Git.
- [x] The hosted database accepted all four migrations. All 11 public tables use RLS. A live run inserted 26 listings from four successful endpoints. Pagination returned 20 and 6 records. The signed Android APK launched to sign-in on the emulator.
- [x] The private scheduler completed sync and discovery. FCM accepted a validation-only request using a short-lived sender token. Service account key creation was blocked by Google policy and remains disabled.
- [ ] Device token persistence and real notification display require an opted-in device.

## 1.0.1 · 2026-12-22
- [x] Corrected internship classification for words such as internal and international.
- [x] Deployed bounded connection retries and scheduler failure reporting. The installed collector completed three due feeds with zero failures.
- [x] Applied migration 005 and verified authenticated access to collection intervals, restricted fields and 27 listings. Dashboard health now follows each feed's schedule.
- [x] Passed 72 Python and database tests, SQL role checks and 10 Flutter tests. Scanned the Android and iOS dependencies.
- [x] Verified the signed Android release through emulator sign-in screen launch and compiled the unsigned iOS release.
- [ ] Verify signed iOS launch on hardware and monitor the collector over longer periods.

## 1.1.0 · Inbox
- [x] Applied the selected Inbox design to sign-in, navigation, search and listing rows. Kept linked attribution, source monitoring and full details accessible.
- [x] Matched Home category filters to the active totals, including dual-category jobs. Verified search retention, category switching, clearing filters and overview access.
- [x] Passed Flutter analysis, 14 Flutter tests and 72 Python and PostgreSQL tests. Tested the light and dark layouts at 440 and 360 logical pixels respectively.
- [x] Confirmed live Home on iPhone 17 Pro Max simulator after session restoration. Verified the signed Android APK and launched to sign-in on a temporary Pixel 7 Pro emulator.

## 1.2–1.3 · Android and account access
- [x] Added two permitted searches and deployed bounded redacted diagnostics and timeout isolation. Verified 38 active jobs, paginated 20 and 18.
- [x] Added on-device text skill comparison, monitored-source insights and owner-assisted password recovery. Switched Android registration to the sender's token format.
- [x] Enabled confirmed email signup with separate membership approval. Added Google PKCE integration, approval retry and a scoped operator command. Confirmed the existing owner has access.
- [x] Verified the signed release on a Pixel 7a, signup navigation, callback handling and disabled-provider messaging. All 99 automated tests and SQL role checks passed.
- [ ] Enable the Google provider once Web OAuth credentials are configured. Verify consent and email delivery outside the project team with approved free mail service.
- [ ] Test authenticated Pixel screens, real recovery and opted-in physical FCM delivery. Keep direct employers pending permission and keep scheduling on the private host until independent infrastructure is approved.

## 1.4 · Owner controls and Pixel verification
- [x] Applied migration 006 and assigned the existing verified owner without embedding any account identity in mobile code. Enabled the current-password requirement for password updates.
- [x] Added owner-only request review, confirmation and refresh, plus a password change form. Rejected self-approval, stale requests, ineligible identities and owner escalation in isolated SQL.
- [x] Passed 78 Python and PostgreSQL tests, SQL role assertions and 25 Flutter tests. Static analysis, dependency checks and secret scans passed.
- [x] Verified Pixel 7a sign-in, insights, upgrade session restoration, owner access, password form, job details and local skill comparison with automatic input clearing.
- [ ] Google provider credentials, external confirmation mail, opted-in FCM delivery, real recovery and physical iOS launch remain unverified. No password was changed or real request approved during QA.

## Collection and notification hardening
- [x] Handle valid empty API/feed results without conflating them with outages; reject unrecognized/empty HTML and isolate malformed RSS/JSON-LD records.
- [x] Add four daily searches on the reviewed Himalayas API, preserve the 12-request cap by deferring excess sources, and accept explicit structured Pakistan locations while rejecting country exclusions.
- [x] Recheck current notification preferences, recover invalid device tokens with bounded retries, and prevent overlapping local scheduler invocations from consuming quota twice.
- [x] Run locked offline worker and operator tests, Ruff, Mypy and Bandit in a clean clone.
- [ ] Verify live collection and complete PostgreSQL integration tests on a suitable host. The cloud worker could not resolve the provider hostname and has no PostgreSQL server tools.
- [ ] Run Flutter checks and wireless device acceptance on the Pixel 7a. Complete Google OAuth, external confirmation email, recovery and physical FCM delivery only after the necessary account/device setup. Direct company crawling remains pending source permission.

## Code organization and redesign · 2026-12-23
- [x] Split the worker's database, source and pipeline modules by responsibility, and separated app startup, authentication and source health in Flutter. Worker, PostgreSQL and Flutter tests pass locally.
- [x] Implemented the selected Paper design with an application progress bar and four tabs. The owner approved four tabs in place of the five in the specification. Replaced untyped row maps with typed models and repositories.
- [x] Added stage filters, stop tracking, choice-based filters and in-place list updates. Added migration 008 for approved link hosts, verified in disposable PostgreSQL.
- [x] Confirmed migration 007 on the hosted project and applied 008 after a private backup. Members receive the two approved hosts; unknown accounts receive none.
- [x] Installed 1.6.0 on the Pixel 7a, signed with the debug key to match the installed app. Verified session restoration and the live Jobs screen.
- [x] Opened Jobs, job details, filters, Saved, Applied and Settings on the Pixel 7a. Saved and Applied were empty. Added README screenshots.
- [x] Fixed unreadable labels on selected alert choices in Settings, with a test in both themes. Installed 1.6.1 on the Pixel 7a and confirmed the labels. 49 Flutter tests pass.
- [ ] Check the progress bar on the Pixel 7a with a tracked job.

## Late sources · 2026-12-23
- [x] Traced overdue sources to the six-source run limit after the Mac slept, timer drift on two-hour sources and full-interval waits after a timeout. Fixed all three without raising the per-batch request cap.
- [x] Installed the updated collector on the Mac with a backup. Nine of ten sources are current after live runs.
- [x] Turned off Arbeitnow with the owner's approval. Its response grew to 3.8 MB, above the 3 MB limit, and none of its 300 current listings were in Pakistan.
- [ ] Confirm that a full catch-up run covers every due source after the Mac has slept.

## Account documentation · 2026-12-24
- [x] Replaced the retired owner approval and recovery steps in the README and setup, security, schema, maintenance and troubleshooting guides. Corrected how to revoke access after migration 007.
- [x] Confirmed Google sign-in on the Pixel 7a from the server session and the phone's activity log: the browser returned to the app and the feed loaded.
- [ ] Verify joining with a second Google account, and a password reset link on the Pixel 7a.

## Closing reminders · 2026-12-29
- [x] Added closing labels, sorting by closing date and reminders scheduled on the phone, with a switch in Settings. No server, migration or paid service is involved.
- [x] Verified delivery with the app killed, after a restart and from a cold start on an Android emulator, using sample jobs. Fixed a job opening twice from one tap.
- [ ] Install 1.7.0 on the Pixel 7a and confirm a reminder there. Test delivery on iOS.

## Icon, follow-ups, alert clarity and wider sources · 2026-12-30
- [x] Installed 1.7.0 on the Pixel 7a. Live closing labels and sorting work.
- [ ] Confirm that a reminder arrives on the Pixel 7a.
- [x] Added a radar icon, follow-up reminders, alert match counts and one-line job rows.
- [x] Added eight daily Himalayas searches for entry-level and worldwide roles, and rules against AI gig work. Tried them live without saving.
- [x] Updated the installed collector on the Mac with a backup. The first run checked eight sources without failures and added 35 jobs.
- [ ] Install 1.8.0 on the Pixel 7a.
