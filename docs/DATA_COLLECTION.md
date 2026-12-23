# Collection and discovery

The supported entry points from the repository root are scripts/run.sh sync, expire, discover and push. Use the relevant worker login for each. The phone never contacts job APIs directly. For an explicitly authorized network smoke test use LIVE_CHECK=1 scripts/db-test.sh. Avoid frequent manual runs as each disposable database starts without schedule history.

```mermaid
flowchart LR
 A[Source configuration] --> B[Allowlist and DNS]
 B --> C[HTTPS with pinned IP and SNI]
 C --> D[Size and media checks]
 D --> E[Adapter and typed fields]
 E --> F[Location evidence and title matching]
 F --> G[Deduplication and persistence]
 G --> H[Job feed]
 E --> I[Discard invalid record and count]
```

Network requests use exact ASCII hosts, port 443 only, no proxies, no compressed bodies, TLS validation, peer confirmation and rechecked redirects. Two attempts per source share a 12-request cap per batch of six sources, with at most two batches per run. Intervals allow ten minutes of slack so a two-hour source is not skipped by the two-hour timer. After a timeout or network failure a source is retried after about two hours; refusals and rate limits wait the full interval. No browser fallback. A failed source leaves prior jobs intact. Three consecutive failures reduce attempts to daily. Structured errors omit URLs, bodies and credentials.

A documented country filter plus an explicit Pakistan entry in locationRestrictions is required on Himalayas. Other adapters use structured location evidence or reviewed employer configuration. Generic worldwide text alone is insufficient. Location eligibility is distinct from employer headquarters. Word-boundary keyword rules prefer the title and fall back to multiple related terms in technical descriptions. Confidence is a rule weight. No ML probabilities. Adjust config/keywords.yaml and run regression tests. Dates without an offset fail validation. Missing fields stay unknown. No currency conversion.

Repeated IDs and canonical links resolve to one record. Cross-source fuzzy comparison for direct sources needs a shared company, long matching description hash, location, mode, level and posting date plus a very close title. A similar title alone is insufficient. Official direct sources take precedence subject to the provider terms. Partial searches never count absence as closure. Data older than seven days becomes unverified. Explicit deadlines expire jobs. Only a reviewed complete snapshot can contribute misses toward the configured threshold.

Discovery generates a query matrix from config/discovery.yaml for a future authorized search provider. Today it extracts employer profile candidates from already retrieved job paths, accepts submitted HTTPS URLs without query strings and reads only explicitly approved sitemaps. Review radar.pending manually. Candidates are never fetched automatically. No enabled general search provider or sitemap. The manual adapter accepts an approved JSON list using Listing fields in memory. Do not commit private exports. There is no email ingestion.
