# Source registry
| Provider | Scope | Target interval | Latest live check |
|---|---|---|---|
| Himalayas | Pakistan ML search | 2 hours | 16 matches |
| Himalayas | Pakistan mobile search | 2 hours | 10 matches |
| Himalayas | Entry-level roles open to Pakistan | Daily | Trial 2026-12-30: 5 matches |
| Himalayas | Seven worldwide searches | Daily | Trial 2026-12-30: 36 distinct matches with the above |
| Remote OK | First API page | 6 hours | 0 matches |
| Arbeitnow | First API page, Europe focused | Off since 2026-12-23 | 0 matches |

This is one sample. No fixtures are inserted into live data. The two Himalayas queries are one provider. See [permission evidence](SOURCE_COMPLIANCE.md). Company candidates live in config/companies.yaml. Official Pakistan presence evidence for [Motive](https://gomotive.com/company/careers/technical-support-engineer/), [Arbisoft](https://arbisoft.com/careers), [Devsinc](https://devsinc.com/career/) and [10Pearls](https://10pearls.com/get-in-touch/) is independent of scraping permission. The remaining candidates are unevaluated. All direct company fetches stay disabled.

## Add a source
1. Review operator identity, PK evidence, official API documentation, terms, robots, attribution, cache rules and quotas. Record date and supporting URLs in SOURCE_COMPLIANCE.md. Public visibility alone is insufficient.
2. Add a unique entry with name, kind, url, interval in minutes and approved false in config/sources.yaml. Use company for JSON-LD or a reviewed CSS anchor selector, ats for common public job JSON, feed for RSS or Atom. Set company and any reviewed apply_hosts. Use 240 minutes or longer for static pages. Never enable a dynamic browser without complete isolation. Greenhouse, Lever, Ashby, SmartRecruiters and Recruitee formats vary. Check their actual field names and availability before enabling. The generic parser does not guarantee complete vendor coverage.
3. Add sanitized fixtures and mapping tests. List any application domain that differs from the source URL in apply_hosts. With migration 008 the app learns approved hosts at sign-in, so no rebuild is needed. Test in isolated PostgreSQL. Set approved true only after review. A changed endpoint needs a fresh name or explicit operator review of the stored base_url. An existing disabled source also needs an administrative change of compliance_status and enabled. Remove approval and disable its database row when terms change.

## Android coverage update
Added Android and Flutter Pakistan searches on the same permitted Himalayas API at six-hour intervals. The first installed run returned 15 and 1 matching records respectively, with overlap across queries. The combined feed reached 38 distinct active jobs across six configured feeds from three providers. All current matches still come from Himalayas. Direct employers remain pending.

## Daily coverage expansion

The four new Pakistan-filtered Himalayas searches are iOS, React Native, AI Engineer and Data Science. Each runs daily, using the same documented no-key API and attribution policy. The scheduler reserves both attempts for at most six due sources per batch and runs up to three batches, so all 17 enabled sources can catch up in one run. Their live results are not yet verified: the cloud environment could not resolve the provider hostname. No company-specific permission or general-search access is inferred.
