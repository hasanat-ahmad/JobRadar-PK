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

The diagram describes target integrations. Active inputs are the approved board endpoints in config/sources.yaml. Workers share no phone state. Each scheduled process obtains a session advisory lock. It passes only conditional request headers to a subprocess with a cleared environment. The parent validates each candidate again and commits one source per transaction. A separate role handles outbound push. A cleared environment is not an OS sandbox. Use a dedicated restricted runner and do not mount unrelated credentials.

```mermaid
sequenceDiagram
 participant W as Ingest
 participant F as Fetch subprocess
 participant P as Approved API
 participant DB as PostgreSQL
 participant N as Sender
 W->>DB: Lock and choose due sources
 W->>F: Name and validators
 F->>P: Pinned HTTPS GET
 P-->>F: Bounded response
 F-->>W: Candidates or error code
 W->>DB: Validate again and upsert references
 DB->>DB: Insert matching outbox events on new job
 N->>DB: Select eligible events and reserve attempt
 N->>N: FCM HTTP v1 with job UUID
 N->>DB: Record acceptance or retry
```

The Flutter app initializes secure storage before connecting. Security-invoker views apply the caller's RLS. JobsCubit discards obsolete requests and issues 20-row pages. Saving or tracking a job publishes a change that every open list applies in place. Details fetch longer text only on demand.

## Where the code lives
Worker, `worker/src/jobradar`:

| Module | Responsibility |
|---|---|
| `cli` | Command entry point. `fetch` and `sitemaps` run without database access. |
| `sync` | One collection run: due sources, isolated fetch, one transaction per source |
| `sources/` | `base` plus adapters in `boards`, `employers` and `feeds`. Register new kinds in `ADAPTERS`. |
| `security` | URL checks and the pinned, bounded HTTPS client |
| `models`, `pipeline`, `classification`, `deduplication` | Validate, clean, classify and match a record |
| `storage` | Job, source result and lifecycle writes |
| `database` | Connections, retries and safe error codes |
| `discovery`, `notifications` | Pending URLs and the FCM outbox sender |

App, `mobile/lib`: `app` holds startup, theme and routing. `core` holds shared helpers, including the list of hosts the app may open in `core/links.dart`. Each folder in `features` owns its pages and logic. Screens receive typed models through `app/services.dart`; only repositories touch database rows.
