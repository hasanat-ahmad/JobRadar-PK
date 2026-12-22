# 1.0.1 · 2026-12-22
The dashboard shows each feed's schedule and distinguishes late feeds from failed attempts. Job ranking recognizes internship terms more accurately. The worker retries transient connection failures and records the stage of a failed run. Mobile checks now include unsigned iOS compilation and native dependency scans.

## Mobile-only update
Android and iOS are the only client targets. Removed the macOS runner and disabled desktop device registration. The independent worker can still run on a Mac.

# 0.1.0 · 2026-12-22
Initial personal build. Three API providers, configurable adapters, pending discovery, transactional PostgreSQL ingestion and RLS, Flutter for Android and macOS, opt-in FCM sender and private automation. Local verification only. See docs/IMPLEMENTATION_PLAN.md for open gates.
