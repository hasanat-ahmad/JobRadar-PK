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

A unique canonical URL and (source_id, external_job_id) bind job identity. New-job events are unique by user, job and type. User-owned records cascade on account deletion. All times use timestamptz. Today uses Asia/Karachi. Every client policy checks for a confirmed account through the private radar schema. No anonymous access. Client source grants exclude network configuration and validators. Only trusted ingestion may write shared jobs. The sender can read pending recipients but cannot insert events. No client writes to the outbox.

The worker prunes run logs after 30 days, pending URLs and inactive tokens after 60 days and events after 30 days. Unreferenced expired listings are removed after 90 days or on the next cleanup for Himalayas. Tracked rows retain a minimal reference and lose detailed descriptions and salaries. Expired Himalayas records are hidden immediately from client queries, including Saved and Applications. Use encrypted private backups for notes.

## Approved link hosts
Migration 008 adds sources.apply_hosts and the approved_hosts function. Members receive only the host names of enabled, approved sources. Endpoints and apply_hosts stay private. The app adds these to its built-in list and still accepts only plain HTTPS links.

## Accounts
Migration 007 replaces owner approval with self-service accounts. The jobradar_account trigger on auth.users runs radar.sync_account, which adds confirmed, non-anonymous accounts to radar.members and removes accounts that no longer qualify. radar.allowed, used by every client policy, checks auth.users directly, so radar.members is a derived index and not the authority. Clients cannot write either table.

Migration 006 added radar.owners and the approval functions. Migration 007 dropped is_feed_owner, pending_accounts and approve_account. The radar.owners table remains for history and has no effect.
