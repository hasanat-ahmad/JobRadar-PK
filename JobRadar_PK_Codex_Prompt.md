# JobRadar PK — Master Codex implementation specification

## 1. Role and objective
Act as a senior full-stack software engineer, Flutter architect, Python data engineer, PostgreSQL architect, DevSecOps engineer and QA engineer. Implement, test, secure and document a working personal job aggregation application, not merely a plan or demonstration. Inspect the existing repository first, preserve valid work, and proceed incrementally.

Collect employment opportunities from Pakistani companies (including remote opportunities) in Mobile Application Development and AI/ML Engineering. Support Flutter, Dart, Android, Kotlin, iOS, Swift, React Native, cross-platform and mobile software engineering; AI, ML, deep learning, data science, computer vision, NLP, generative AI, LLM, MLOps and applied AI roles. Include internships, graduate, junior, mid-level and senior positions, full-time, part-time and contract work, remote, onsite and hybrid. Prioritize internships and junior roles by default. Verify Pakistan relevance rather than relying on a single keyword.

## 2. Non-negotiable zero-cost constraint
Target PKR 0/month. No paid APIs, AI services, proxies, scraping services, cloud servers, licenses, app-store distribution or credit-card requirements. Never enable billing or upgrade automatically. Verify current official free-tier terms, quotas and acceptable-use policies before integration; record findings in `docs/FREE_TIER_AUDIT.md`. Enforce conservative usage budgets, including CI minutes, storage, egress and requests. Stop or degrade gracefully before exceeding allowances. Disable features that cannot be provided securely, compliantly and for free. No claim of guaranteed uptime or exhaustive internet coverage.

## 3. Technology stack and architecture
- Flutter/Dart, flutter_bloc (Cubit for simple states, BLoC for complex workflows), GoRouter, Supabase Flutter SDK, Firebase Cloud Messaging, appropriate platform secure storage, Material 3.
- Python 3.11+ supported stable version, HTTPX, BeautifulSoup4, lxml, Playwright only for permitted dynamic pages, Pydantic, bounded retries with Tenacity, RapidFuzz, optional local scikit-learn.
- Supabase PostgreSQL, Auth, REST API, SQL migrations and Row Level Security (RLS). No continuously hosted FastAPI server required for MVP.
- GitHub Actions scheduled workers and manual dispatch; secrets stored securely.
- Pytest, Ruff, Mypy/Pyright, Bandit, pip-audit, Flutter Test, bloc_test, Mocktail, Dart Analyzer, Gitleaks and OSV-Scanner or equivalents. Lock compatible dependencies.

```mermaid
flowchart TD
 A[Job boards] --> D[Source adapters]
 B[Company career pages] --> D
 C[Automated discovery] --> D
 D --> E[Scheduled Python worker]
 E --> F[Validate and sanitize]
 F --> G[Normalize, classify, deduplicate]
 G --> H[Supabase PostgreSQL]
 H --> I[Supabase Auth and REST API]
 H --> J[Notification outbox and worker]
 J --> K[Firebase Cloud Messaging]
 I --> L[Flutter mobile app]
 K --> L
```

Collection must run independently of the phone. Do not scrape inside Flutter. Avoid unnecessary microservices, Kubernetes, Redis and Celery.

## 4. Hybrid collection — all three strategies
### A. Job boards
Investigate LinkedIn Jobs, Indeed Pakistan, Rozee.pk, Mustakbil, Jobz.pk and other legitimate platforms. Audit official APIs, RSS/Atom, authorized exports and alerts, robots.txt and terms. Prefer documented APIs, authorized feeds, structured public data, permitted static HTML, then permitted browser extraction. Never bypass authentication, CAPTCHA, anti-bot mechanisms, paywalls, rate limits or access restrictions. Do not use unauthorized LinkedIn/Indeed scrapers. Where scraping is prohibited, consider user-authorized job alert email ingestion or manual exports if compliant and free. Document unsupported sources.

### B. Company careers
Create a configurable registry. Candidate companies (not verified sources): Systems Limited, NETSOL, 10Pearls, Devsinc, Arbisoft, Contour Software, Tkxel, VentureDive, Motive, S&P Global Pakistan, i2c, CureMD, Confiz, DPL, Emumba, Teradata Pakistan, Folio3, NorthBay Solutions and Techlogix. Verify official domains, Pakistan presence and permitted access before enabling. Support documented public ATS interfaces (Greenhouse, Lever, Ashby, SmartRecruiters, Recruitee), JSON-LD JobPosting, public feeds, career sitemaps, static HTML and permitted dynamic pages. Prefer structured data. Adding a company should require minimal code changes.

### C. Automated internet-wide discovery
Create a replaceable discovery-provider interface. Generate queries combining roles, skills, cities, experience, work modes and employment types. Cover Islamabad, Rawalpindi, Lahore, Karachi, Peshawar, Faisalabad, Multan, Sialkot, Abbottabad and other cities, plus Pakistan-wide remote roles. Examples: `Flutter Developer internship Pakistan`, `Junior AI Engineer Islamabad`, `Machine Learning Engineer Lahore hiring`, `React Native Developer Karachi careers`, `Computer Vision Engineer Rawalpindi`.

Use only genuinely free permitted search interfaces or documented APIs. Do not assume Google Search offers unlimited free access. If no compliant free search provider exists, use permitted sitemaps, public business directories, authorized feeds, manual URL submissions and registry expansion; document reduced coverage. Discovered domains enter pending verification before fetching. Validate every URL. Never fabricate integrations.

## 5. Source adapter architecture
Define `BaseJobSource` with async `fetch_jobs()`, `normalize(raw_job)` and async `health_check()`. Separate adapters for job boards, company careers, ATS, feeds, discovery and manual ingestion. Each supports timeouts, bounded retries with jitter, rate limits, structured errors, independent fixtures/tests, health monitoring and graceful failure. Use ETag/Last-Modified conditional requests where supported. One source failure must not stop others.

## 6. Scheduling and resource limits
GitHub Actions: default collection every two hours; structured feeds/APIs every two hours, static pages every four hours, browser extraction every six to twelve hours, discovery and expiry verification daily. These are configurable targets, not guaranteed execution times. Use concurrency controls, non-overlapping runs, execution timeouts, per-source and global request budgets, circuit breakers, run summaries and last successful timestamps. Minimize browser launches. Track execution minutes and free-tier consumption. Document inactivity and scheduling limitations. Preserve existing data on failure and display stale status honestly.

## 7. Processing pipeline
Raw job → schema validation → sanitization → normalization → Pakistan relevance → domain and experience classification → skills → deduplication → transactional upsert → notification eligibility.

Normalize title, company, description, location, country, work mode, employment type, experience, skills, salary/currency, apply/source URLs, posting date, deadline, discovery and verification timestamps. Missing information stays null/unknown. Never invent salary, dates or work modes.

Start with title matching, configurable keywords, regex, skill dictionaries, description analysis, negative keywords and confidence thresholds. Categories: MOBILE_DEVELOPMENT, AI_ML, BOTH, IRRELEVANT, UNCERTAIN. Explain matching reasons. Exclude mobile sales/repair, nontechnical AI marketing and data entry false positives. Optional local ML later; no paid LLMs.

## 8. Deduplication and lifecycle
Use source external IDs, canonical URLs, normalized company/title, location/work mode, description fingerprints (SHA-256), and RapidFuzz similarity. Preserve all source references and prefer official apply URLs. Avoid merging distinct vacancies with similar titles. Enforce unique constraints, transactional idempotent upserts and notification deduplication.

Statuses: ACTIVE, UNVERIFIED, POSSIBLY_EXPIRED, EXPIRED, REMOVED. Distinguish source/network failure from actual job disappearance, explicit closure or expired deadlines. Require configurable verification thresholds before marking expired. Never label discovery time as posting time.

## 9. Database schema
Create version-controlled Supabase SQL migrations with UUID/appropriate keys, foreign keys, unique/check constraints, UTC timestamps, indexes, pagination support, RLS and retention policies.

| Table | Required fields (in addition to appropriate IDs/timestamps) |
|---|---|
| companies | name, normalized_name, official_website, careers_url, country, city, verification_status |
| sources | company_id, name, source_type, base_url, adapter_type, enabled, collection_interval, compliance_status, last_attempt_at, last_success_at, consecutive_failures |
| jobs | company_id, title, normalized_title, description, category, classification_confidence, classification_reasons, location, country, work_mode, employment_type, experience_level, minimum_experience, maximum_experience, skills, salary_min, salary_max, salary_currency, apply_url, canonical_url, fingerprint, posted_at, discovered_at, updated_at, last_seen_at, last_verified_at, expires_at, status |
| job_sources | job_id, source_id, external_job_id, original_url, first_seen_at, last_seen_at |
| scrape_runs | started_at, completed_at, status, sources_attempted, sources_succeeded, sources_failed, jobs_discovered, jobs_inserted, jobs_updated, duplicates_detected, sanitized_error_summary |
| source_run_logs | scrape_run_id, source_id, status, duration_ms, records_collected, sanitized_error_message |
| user_preferences | user_id, preferred_categories, preferred_locations, preferred_work_modes, preferred_experience_levels, preferred_employment_types, notification_enabled, notification_frequency |
| saved_jobs | user_id, job_id, saved_at |
| applications | user_id, job_id, application_status, applied_at, notes |
| device_tokens | user_id, token, platform, last_seen_at |
| notification_events | user_id, job_id, notification_type, delivery_status, attempt_count, sent_at |

Do not retain unnecessary raw HTML. Implement log and obsolete-data retention.

## 10. Flutter architecture and features
Feature-first pragmatic clean architecture: app/router/theme, core/config/constants/errors/network/security/services/utils/widgets, features/authentication/dashboard/jobs/search/saved_jobs/applications/notifications/analytics/sources/settings. Substantial features use data (models, datasources, repositories), domain (entities, repository interfaces, use cases), presentation (BLoC/Cubit, pages, widgets). SOLID, dependency injection, immutable states, typed errors and reusable widgets. No business logic in UI widgets.

- Authentication: provision authorized personal account, disable unrestricted signup, secure sign-in, session restoration/expiry, logout and recovery where available.
- Dashboard: active jobs, new discoveries today, mobile and AI/ML counts, internships, remote jobs, monitored sources, last successful sync, source health and latest relevant jobs.
- Discover: pagination, pull-to-refresh, search, sorting, filters, loading skeletons, empty/error/retry states, optional read-only cache. Filters: category, company, city, work mode, experience, employment type, skills, posting/discovery date, salary where available, source and status.
- Details: all available job fields, source attribution, verification timestamp, bookmark/share/apply. Open validated HTTPS application links in system browser; never auto-apply.
- Saved: add/remove, search/filter, clearly label expired listings.
- Application tracker: INTERESTED, SAVED, APPLIED, ASSESSMENT, INTERVIEW, OFFER, REJECTED, WITHDRAWN; private notes and timestamps.
- Source health: enabled sources, type, last attempt/success, job counts, unavailable and pending sources; no privileged configuration exposed.
- Settings: preferences, notifications, dark/light/system theme, account and data deletion.

Modern restrained Material 3 design, neutral palette plus one accent, accessible contrast, consistent typography/spacing, responsive Android/iOS layouts, restrained animation. Navigation: Home | Discover | Saved | Applications | Settings. Prioritize privately installed Android APK and Apple Silicon macOS compatibility. Document iOS signing limitations; no paid store distribution.

## 11. Notifications
Use free Firebase Cloud Messaging via official HTTP v1 from the trusted scheduled worker, not paid Cloud Functions. Register/refresh/revoke device tokens; preferences, foreground/background handling, validated deep links, invalid token cleanup, bounded retries and delivery tracking. Persist events in a database-backed outbox before sending. Deduplicate notifications. Keep payloads minimal; never expose administrative credentials to Flutter. Notify only for newly discovered jobs matching preferences.

## 12. Security — mandatory release gates
Create `docs/THREAT_MODEL.md` and `docs/SECURITY.md` before implementation: assets, trust boundaries, threats, mitigations and residual risks. Follow relevant OWASP MASVS and API security guidance. No software is guaranteed vulnerability-free.

### Secrets and identity
Never hardcode service-role keys, DB passwords, Firebase credentials, signing keys or private tokens. Use GitHub Secrets, environment variables, ignored local configuration and platform secure storage. `.env.example` contains placeholders only. Client publishable keys are acceptable only with effective RLS. Never log secrets. Restrict account creation, derive user identity from authenticated sessions, enforce authorization server-side and use secure session handling.

### Database authorization
Enable RLS on every exposed table. Only authorized account(s) may read permitted jobs; mobile clients cannot modify collected jobs or scraper logs. Users may access only their own saved jobs, applications, preferences and tokens. Restrict grants, function execution and search paths; parameterize queries. Prefer dedicated least-privilege ingestion identity; isolate any unavoidable service-role key to trusted persistence code, not untrusted scraping processes. Test anonymous, authenticated, cross-user and privileged access.

### SSRF and scraper isolation
Treat URLs as hostile. Permit only approved HTTP(S) domains and safe ports; reject credentials, localhost, loopback, private/link-local/reserved/unspecified IPs, cloud metadata, internal hostnames and non-web schemes. Validate DNS and actual connection destinations, every redirect, IPv4/IPv6 alternate representations and DNS rebinding. Apply equivalent restrictions to Playwright subresources, redirects, WebSockets and navigation; isolate browser processes from secrets and internal networks. Disable dynamic scraping when safe enforcement is unavailable. Newly discovered domains require verification.

### Untrusted content and transport
Validate schemas, lengths, Unicode, content types and response sizes; sanitize HTML, use safe XML parsing, prevent decompression bombs, reject unsafe URLs. Render descriptions as plain text, never execute embedded JS or instructions. Require TLS verification, HTTPS production API, bounded timeouts/retries/redirects/connections, rate limits; no unrestricted Android cleartext traffic. Minimize permissions, validate deep links, avoid unnecessary WebViews and sensitive crash logs.

### CI and supply chain
Default GitHub Actions permissions to `contents: read`; pin third-party actions to reviewed immutable SHAs. No secrets in untrusted PR workflows; avoid dangerous pull_request_target, shell interpolation of untrusted content, credential leakage in artifacts. Lock dependencies, scan Python/Dart packages, workflows and secrets, remove unused packages. Fail on unresolved high/critical findings unless explicitly reviewed and approved. No proxy rotation or evasion. Collect only necessary job information, not private profiles or unnecessary recruiter data. No ads/tracking SDKs or external AI processing of personal data.

## 13. Reliability and testing
Structured errors: NETWORK_ERROR, TIMEOUT, RATE_LIMITED, ACCESS_DENIED, PARSING_ERROR, VALIDATION_ERROR, SOURCE_UNAVAILABLE, DATABASE_ERROR, AUTHENTICATION_ERROR, NOTIFICATION_ERROR, SECURITY_REJECTION, QUOTA_EXCEEDED. Isolate source failures, quarantine malformed records, preserve data, sanitize logs, recover notification failures, show accurate sync status.

- Python unit tests: normalization, URL validation, classification, skills, experience, dates/salary, deduplication, expiry, rate limits, retries, notification eligibility.
- Adapter tests: sanitized HTML/JSON fixtures, missing fields, changed layouts, invalid JSON, empty responses, redirects, timeouts and HTTP errors. Routine tests must not depend on live sites.
- Integration tests: pipeline, migrations, upserts, references, outbox, lifecycle, Auth, RLS, scheduling; isolated/local test environments, never destructive production tests.
- Flutter tests: repositories, BLoC/Cubit, widgets, navigation, authentication, filters, pagination, bookmarks and application tracking.
- Security tests: SQL injection, SSRF/private network, malicious redirects, DNS rebinding, unsafe markup/schemes, oversized responses, unauthorized writes, cross-user access, expired sessions, secret leaks, notification abuse, dependency and workflow risks.
- Target 80% meaningful coverage for critical business/security logic. Do not inflate coverage or suppress failures.

## 14. CI/CD
Create `.github/workflows/collect_jobs.yml`, `discover_sources.yml`, `verify_expired_jobs.yml`, `python_ci.yml`, `flutter_ci.yml`, `security_scan.yml`, `android_build.yml`. Python CI runs locked install, Ruff, types, Pytest, coverage, dependency checks and Bandit. Flutter CI runs formatting, analyzer, tests and build verification. Security CI scans secrets, dependencies and workflows. Android build produces privately installable APK with local release signing; never commit signing secrets. Minimize execution minutes and artifact retention.

## 15. Repository structure
```text
jobradar-pk/
├── mobile/ (lib, test, integration_test, android, ios, pubspec.yaml)
├── worker/
│   ├── src/jobradar/ (config, sources, discovery, models, pipeline,
│   │   classification, deduplication, database, notifications, security, monitoring, cli.py)
│   ├── tests/
│   ├── fixtures/
│   └── pyproject.toml
├── supabase/ (migrations, seed.sql, tests)
├── config/ (companies.yaml, sources.yaml, keywords.yaml, discovery.yaml, limits.yaml)
├── scripts/
├── docs/
├── .github/workflows/
├── .env.example
├── .gitignore
├── AGENTS.md
├── README.md
├── SECURITY.md
├── CHANGELOG.md
└── LICENSE
```

## 16. Future features (after MVP)
Optional local resume parsing and matching: explainable relevance score, matching/missing skills and experience; no third-party CV upload. Job-market analytics: skill demand, hiring companies, cities, work modes, internships, experience and trends, clearly limited to monitored sources. Optional local TF-IDF/embeddings for semantic search; no paid vector database.

## 17. Implementation phases
0. Inspect repository/tools; audit free tiers and source compliance; create architecture, threat model, roadmap, AGENTS.md and conventions.
1. Foundation: monorepo, Python/Flutter tooling, environment handling, Supabase migrations/Auth/RLS, CI/security.
2. Collection engine: adapter interface, at least three verified compliant real sources if available, all three strategy abstractions, normalization/classification/deduplication, URL security, persistence and health. Demonstrate real collection before advanced UI.
3. Hybrid expansion: verified company registry, ATS, permitted boards, discovery, pending verification and schedules.
4. Flutter: auth, navigation, design system, dashboard, feed, filters, details, saved jobs, applications, settings and source monitoring.
5. Automation: scheduled/manual workflows, expiry verification, FCM, deduplication, deep links and quotas.
6. Security and QA: execute tests and review authentication, RLS, network, URLs, secrets, dependencies, workflows; fix findings and regressions.
7. Deployment/documentation: Supabase/Firebase/GitHub Secrets setup, workflow activation, APK, private installation, macOS setup, maintenance, backup/recovery and limitations.

After each phase run tests, fix issues, update documentation and report completed/remaining work, security findings, blockers and deviations. Maintain checklist in `docs/IMPLEMENTATION_PLAN.md`.

## 18. Documentation
Maintain README.md, AGENTS.md, SECURITY.md, CHANGELOG.md and docs/ARCHITECTURE.md, IMPLEMENTATION_PLAN.md, DATABASE_SCHEMA.md, DATA_COLLECTION.md, SOURCE_COMPLIANCE.md, SOURCE_REGISTRY.md, FREE_TIER_AUDIT.md, THREAT_MODEL.md, SECURITY.md, TESTING.md, DEPLOYMENT.md, MAINTENANCE.md, TROUBLESHOOTING.md, KNOWN_LIMITATIONS.md. Include Mermaid architecture, ERD, data flow and critical sequence diagrams, setup/env variables, source integration, security decisions, testing commands, deployment and actual limitations. Documentation must reflect actual implementation.

## 19. Acceptance criteria
- Flutter builds and privately installable Android APK produced; secure Auth works.
- Migrations execute; RLS and unauthorized/cross-user access tests pass.
- Real jobs collected from verified permitted sources; all three strategy abstractions implemented with working providers where available; unsupported sources documented.
- Mobile/AI classification, deduplication, PostgreSQL persistence, scheduled/manual collection and job lifecycle work.
- Feed, search, filters, bookmarks, application tracker and source health work.
- Notifications verified when credentials available; source failures isolated and stale data indicated.
- Malicious URLs rejected; no privileged secrets in repository or mobile builds.
- Automated tests and static analysis pass; no unresolved known high/critical security findings without explicitly reviewed acceptance.
- Complete deployment instructions, zero paid dependencies, verified free-tier limitations and honest coverage/reliability/security limitations.

Do not claim production readiness until verified. No fictional production data, placeholder features presented as complete, invented endpoints, bypasses, suppressed security errors, destructive operations without approval, unrelated overwrites, credential commits, paid resources or external deployment/publication without explicit approval. Use small logical increments and sensible defaults. Ask only for credentials, external setup, destructive actions, deployment approval or genuinely blocking decisions.

## 20. Begin implementation now
Inspect the repository and environment, create roadmap, audit services and sources, establish hybrid architecture and threat model, initialize structure, implement and verify real collection, then database and remaining phases. If credentials are unavailable, implement local alternatives and document exact setup steps; do not stop all work. At completion report implemented features, architecture, verified and unsupported sources, test/security results, residual risks, quota estimates, manual configuration, deployment/APK instructions, limitations and future improvements.
