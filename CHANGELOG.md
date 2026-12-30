# Unreleased
## 1.8.0
A radar app icon replaces the default Flutter logo. The phone reminds you to follow up a week after you apply. Settings shows how many current jobs match your alert choices and explains when a city rules them all out. Job rows keep the deadline and source on one line.

Eight daily Himalayas searches add entry-level jobs and worldwide roles that accept applicants in Pakistan. AI training gigs and task creation listings are left out.

## 1.7.0
Jobs closing within a week say so in the list, and lists can be sorted by closing date. The phone reminds you two days before a job you saved or marked To apply closes. Reminders are scheduled on the phone, need no server, and can be switched off in Settings.

## Collector
A run now catches up on every due source instead of six, no longer skips two-hour sources that are seconds early, and retries temporary failures after about two hours instead of a full interval. Arbeitnow is off because its response outgrew the size limit and it had no Pakistan listings.

## 1.6.1
Selected alert choices in Settings have readable labels again.

## 1.6.0 · Paper
New black and white design with light and dark themes and four tabs; Discover merged into Jobs. Applications have a progress bar, stage tabs and an option to stop tracking. Filters and alert preferences are choices instead of typed codes. Saving or opening a job no longer reloads the list. Migration 008 lets the app open links for newly approved sources without an update. Schibsted Grotesk is bundled under the SIL Open Font License.

Reorganized the worker into focused modules and the app into feature folders. No intended behavior change, except that a failed project connection keeps the values already typed.

Harden source adapters and notification delivery, add daily iOS, React Native, AI Engineer and Data Science searches under the existing request budget, improve explicit Pakistan location matching, and serialize private scheduler runs. Live provider and physical-device verification remain pending.

# 1.4.0 · 2026-12-22
Owners can review and approve verified accounts on the phone. Members can change their password in Settings. Migration 006 and an explicitly assigned owner are required to use approvals.

# 1.3.0 · 2026-12-22
Added email registration, a Google sign-in option with a provider check, mobile PKCE callbacks, and a separate account approval step. Owner tools accept account identifiers at runtime.

# 1.2.0 · 2026-12-22
Expanded Android and Flutter coverage. Added private skill comparison, monitored job insights and an owner-assisted reset screen. Android notification registration now uses the same token type as the sender. The collector isolates malformed rows and preserves completed feed responses after a fetch timeout.

# 1.1.0 · 2026-12-22
Inbox brings search, category filters and bookmarks to Home. The sync status opens the detailed overview. Sign-in has a password visibility control. The light and dark themes share the same typography and navigation.

# 1.0.1 · 2026-12-22
The dashboard shows each feed's schedule and distinguishes late feeds from failed attempts. Job ranking recognizes internship terms more accurately. The worker retries transient connection failures and records the stage of a failed run. Mobile checks now include unsigned iOS compilation and native dependency scans.

## Mobile-only update
Android and iOS are the only client targets. Removed the macOS runner and disabled desktop device registration. The independent worker can still run on a Mac.

# 0.1.0 · 2026-12-22
Initial personal build. Three API providers, configurable adapters, pending discovery, transactional PostgreSQL ingestion and RLS, Flutter for Android and macOS, opt-in FCM sender and private automation. Local verification only. See docs/IMPLEMENTATION_PLAN.md for open gates.
