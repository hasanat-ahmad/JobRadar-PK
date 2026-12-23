"""Write jobs, source results and lifecycle changes to PostgreSQL."""

import json

from psycopg import sql

from .config import LIMIT
from .deduplication import similar
from .pipeline import process
from .security import host


def save(db, cfg, sid, raw):
    j = process(
        raw,
        {host(cfg["url"]), *cfg.get("apply_hosts", [])},
        cfg.get("verified_pk", False),
    )
    if not j or j["status"] == "EXPIRED":
        return 0
    company = j.pop("company")
    external = j.pop("external_id")
    j["attribution"] = cfg["name"]
    j["company_id"] = db.execute(
        """insert into companies(name,normalized_name) values(%s,%s)
 on conflict(normalized_name) do update set name=excluded.name returning id""",
        (company, company.casefold()),
    ).fetchone()["id"]
    existing = db.execute(
        """select j.* from jobs j where canonical_url=%s or id in (select job_id from job_sources where source_id=%s and external_job_id=%s)""",
        (j["canonical_url"], sid, external),
    ).fetchone()
    if not existing and cfg["kind"] in ("ats", "company", "feed", "manual"):
        candidates = db.execute(
            """select * from jobs where company_id=%s and fingerprint=%s and attribution not like 'Himalayas%%'
   and not exists(select from job_sources where job_id=jobs.id and source_id=%s) limit 10""",
            (j["company_id"], j["fingerprint"], sid),
        )
        existing = next((x for x in candidates if similar(j, x)), None)
    if existing:
        jid = existing["id"]
        if existing["attribution"] != cfg["name"] and cfg["kind"] not in (
            "company",
            "ats",
        ):
            for key in ("apply_url", "canonical_url", "attribution"):
                j.pop(key)
        db.execute(
            sql.SQL(
                "update jobs set {},updated_at=now(),last_seen_at=now(),last_verified_at=now() where id=%s"
            ).format(
                sql.SQL(",").join(sql.SQL("{}=%s").format(sql.Identifier(k)) for k in j)
            ),
            [*j.values(), jid],
        )
    else:
        jid = db.execute(
            sql.SQL(
                "insert into jobs({},last_verified_at) values({},now()) returning id"
            ).format(
                sql.SQL(",").join(map(sql.Identifier, j)),
                sql.SQL(",").join(sql.Placeholder() for k in j),
            ),
            list(j.values()),
        ).fetchone()["id"]
    db.execute(
        """insert into job_sources(job_id,source_id,external_job_id,original_url) values(%s,%s,%s,%s)
 on conflict(source_id,external_job_id) do update set last_seen_at=now(),misses=0,original_url=excluded.original_url""",
        (jid, sid, external, raw["apply_url"]),
    )
    return 2 if existing else 1


def expire(db):
    db.execute(
        """update jobs set status='EXPIRED',updated_at=now() where expires_at<=now() and status in ('ACTIVE','UNVERIFIED','POSSIBLY_EXPIRED')"""
    )
    db.execute(
        """update jobs set status='UNVERIFIED' where status='ACTIVE' and last_seen_at<now()-interval '7 days'"""
    )
    db.execute("delete from scrape_runs where started_at<now()-interval '30 days'")
    db.execute("delete from radar.pending where created_at<now()-interval '60 days'")


def diagnostic(data):
    error = data.get("error")
    if not data.get("invalid"):
        return error
    entries = []
    for item in data.get("quarantine", [])[:10]:
        digest = item.get("fingerprint", "")
        if (
            item.get("stage") in ("normalize", "validate")
            and len(digest) == 64
            and all(c in "0123456789abcdef" for c in digest)
        ):
            entries.append({"stage": item["stage"], "fingerprint": digest})
    return json.dumps(
        {
            "error": error or "VALIDATION_ERROR",
            "invalid": int(data["invalid"]),
            "quarantine": entries,
        }
    )


def record(db, run, cfg, sid, data, duration):
    err = data.get("error")
    counts = [0, 0, 0]
    if not err:
        for raw in data["jobs"]:
            counts[save(db, cfg, sid, raw)] += 1
        if (
            cfg.get("complete_snapshot")
            and not data.get("invalid")
            and not data.get("unchanged")
            and data["total"] < 100
        ):
            db.execute(
                "update job_sources set misses=misses+1 where source_id=%s and last_seen_at<now()",
                (sid,),
            )
            db.execute(
                """update jobs set status=case when m>=%s then 'EXPIRED' else 'POSSIBLY_EXPIRED' end
    from (select job_id,min(misses) m from job_sources group by job_id) refs
    where id=job_id and m>0 and status in ('ACTIVE','POSSIBLY_EXPIRED')""",
                (LIMIT["misses"],),
            )
        if data.get("unchanged"):
            db.execute(
                """update jobs j set last_verified_at=now(),last_seen_at=now(),status='ACTIVE'
            from job_sources x where x.job_id=j.id and x.source_id=%s and x.misses=0
            and x.last_seen_at>=(select last_success_at from sources where id=%s)
            and j.status in ('UNVERIFIED','ACTIVE') and (expires_at is null or expires_at>now())""",
                (sid, sid),
            )
            db.execute(
                """update job_sources set last_seen_at=now() where source_id=%s and
            last_seen_at>=(select last_success_at from sources where id=%s)""",
                (sid, sid),
            )
        v = data.get("validators", {})
        db.execute(
            """update sources set last_success_at=now(),last_attempt_at=now(),consecutive_failures=0,
   job_count=coalesce(%s,job_count),etag=case when %s then etag else %s end,modified=case when %s then modified else %s end where id=%s""",
            (
                None if data.get("unchanged") else sum(counts[1:]),
                bool(data.get("unchanged")),
                v.get("etag"),
                bool(data.get("unchanged")),
                v.get("last-modified"),
                sid,
            ),
        )
    else:
        db.execute(
            "update sources set last_attempt_at=now(),consecutive_failures=consecutive_failures+1 where id=%s",
            (sid,),
        )
    db.execute(
        """insert into source_run_logs(scrape_run_id,source_id,status,duration_ms,records_collected,sanitized_error_message)
 values(%s,%s,%s,%s,%s,%s)""",
        (
            run,
            sid,
            "FAILED" if err else "OK",
            duration,
            sum(counts[1:]),
            diagnostic(data),
        ),
    )
    db.execute(
        """update scrape_runs set sources_attempted=sources_attempted+1,sources_succeeded=sources_succeeded+%s,sources_failed=sources_failed+%s,
 jobs_discovered=jobs_discovered+%s,jobs_inserted=jobs_inserted+%s,jobs_updated=jobs_updated+%s,duplicates_detected=duplicates_detected+%s where id=%s""",
        (
            int(not err),
            int(bool(err)),
            sum(counts[1:]),
            counts[1],
            counts[2],
            counts[2],
            run,
        ),
    )
