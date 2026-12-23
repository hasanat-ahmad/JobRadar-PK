# Database
Apply migrations once in numerical order. 001 creates tables, roles and policies, 002 adds client projections, 003 limits expired data and 004 restricts new device registrations to Android and iOS. Migration 005 grants authenticated clients read access to collection_interval in minutes under existing row policies. Source URLs remain restricted. Existing desktop tokens are ignored until retention cleanup. Supabase supplies auth.users and auth.uid(). The local equivalents in supabase/tests/auth.sql are strictly test fixtures. The seed contains no invented jobs.

```mermaid
erDiagram
 companies ||--o{ jobs : employs
 companies o|--o{ sources : owns
 jobs ||--o{ job_sources : identifies
 sources ||--o{ job_sources : contributes
 scrape_runs ||--o{ source_run_logs : records
 sources ||--o{ source_run_logs : reports
 users ||--o| members : authorized
 users ||--o| user_preferences : configures
 users ||--o{ saved_jobs : saves
 jobs ||--o{ saved_jobs : saved
 users ||--o{ applications : tracks
 jobs ||--o{ applications : target
 users ||--o{ device_tokens : registers
 users ||--o{ notification_events : receives
 jobs ||--o{ notification_events : triggers
```

A unique canonical URL and (source_id, external_job_id) bind job identity. New-job events are unique by user, job and type. User-owned records cascade on account deletion. All times use timestamptz. Today uses Asia/Karachi. Membership is checked in the private radar schema on every client policy. No anonymous access. Client source grants exclude network configuration and validators. Only trusted ingestion may write shared jobs. The sender can read pending recipients but cannot insert events. No client writes to the outbox.

The worker prunes run logs after 30 days, pending URLs and inactive tokens after 60 days and events after 30 days. Unreferenced expired listings are removed after 90 days or on the next cleanup for Himalayas. Tracked rows retain a minimal reference and lose detailed descriptions and salaries. Expired Himalayas records are hidden immediately from client queries, including Saved and Applications. Use encrypted private backups for notes.

## Approved link hosts
Migration 008 adds sources.apply_hosts and the approved_hosts function. Members receive only the host names of enabled, approved sources. Endpoints and apply_hosts stay private. The app adds these to its built-in list and still accepts only plain HTTPS links.

## Feed ownership
Migration 006 adds radar.owners. Each owner must be a member, and removal of the membership cascades to the owner row. There is no client write grant on either table. The authenticated is_feed_owner function checks only the caller. The owner-only pending_accounts function returns up to 50 confirmed, non-anonymous applicant UUIDs and email addresses, oldest first. The approve_account function checks the owner role again and grants membership only when both reviewed identifiers still match a confirmed account. New members receive no owner permissions. No approval changes saved jobs, preferences or private notes.
