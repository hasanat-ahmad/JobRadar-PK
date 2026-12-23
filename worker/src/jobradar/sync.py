"""One collection run: choose due sources, fetch them in isolation, store results."""

import json
import subprocess
import time

import psycopg

from .config import LIMIT, ROOT, config
from .database import QuotaExceeded
from .storage import expire, record


def bounded_plan(plan):
    """Reserve both attempts per source; defer oldest unchecked sources fairly."""
    capacity = LIMIT["requests"] // LIMIT["per_source"]
    ordered = sorted(
        plan.items(),
        key=lambda item: (
            item[1][1]["last_attempt_at"] is not None,
            item[1][1]["last_attempt_at"],
        ),
    )
    return dict(ordered[:capacity])


def due_sources(db):
    """Register approved sources and return those whose interval has elapsed."""
    plan = {}
    for c in config("sources"):
        if c.get("approved") is not True:
            continue
        row = db.execute(
            """insert into sources(name,source_type,adapter_type,base_url,enabled,compliance_status,collection_interval)
  values(%s,%s,%s,%s,true,'APPROVED',%s) on conflict(name) do update set collection_interval=excluded.collection_interval
  returning *,enabled and compliance_status='APPROVED' and (last_attempt_at is null or last_attempt_at<now()-make_interval(mins=>case when consecutive_failures>=%s then 1440 else collection_interval end)) due""",
            (
                c["name"],
                c["kind"],
                c["kind"],
                c["url"],
                c["interval"],
                LIMIT["open_after"],
            ),
        ).fetchone()
        if c.get("apply_hosts"):
            db.execute(
                "update sources set apply_hosts=%s where id=%s",
                (c["apply_hosts"], row["id"]),
            )
        if (
            row["due"]
            and row["base_url"] == c["url"]
            and row["adapter_type"] == c["kind"]
        ):
            plan[c["name"]] = (c, row)
    return bounded_plan(plan)


def fetch(plan):
    """Fetch in a child process that never sees database credentials."""
    headers = {
        name: {
            k: v
            for k, v in [
                ("if-none-match", r["etag"]),
                ("if-modified-since", r["modified"]),
            ]
            if v
        }
        for name, (_, r) in plan.items()
    }
    results = {}
    try:
        p = subprocess.run(
            [str(ROOT / "scripts/fetch.sh"), "scheduled"],
            cwd=ROOT,
            env={"PATH": "/usr/bin:/bin"},
            input=json.dumps(headers),
            capture_output=True,
            text=True,
            timeout=125,
            check=True,
        )
        output = p.stdout
    except subprocess.TimeoutExpired as timeout:
        # Only consume complete newline-delimited responses from the child.
        output = (
            (timeout.stdout or b"").decode("utf8", errors="replace").rpartition("\n")[0]
        )
    except (subprocess.SubprocessError, ValueError, KeyError):
        output = ""
        print("SOURCE_UNAVAILABLE")
    for line in output.splitlines():
        try:
            d = json.loads(line)
            if isinstance(d, dict) and d.get("name") in plan:
                results[d["name"]] = d
        except (ValueError, TypeError):
            continue
    return results


def store(db, run, plan, results, start):
    """Commit each source separately so one failure cannot undo another."""
    for name, (c, r) in plan.items():
        try:
            with db.transaction():
                record(
                    db,
                    run,
                    c,
                    r["id"],
                    results.get(name, {"error": "SOURCE_UNAVAILABLE"}),
                    int((time.monotonic() - start) * 1000),
                )
        except (psycopg.Error, ValueError, KeyError, TypeError):
            with db.transaction():
                record(db, run, c, r["id"], {"error": "DATABASE_ERROR"}, 0)


def sync(db):
    if not db.execute("select pg_try_advisory_lock(51033) locked").fetchone()["locked"]:
        return
    db.execute("select radar.prune()")
    expire(db)
    if (
        db.execute("select pg_database_size(current_database()) bytes").fetchone()[
            "bytes"
        ]
        >= 350000000
    ):
        raise QuotaExceeded()
    run = db.execute(
        "insert into scrape_runs(status) values('RUNNING') returning id"
    ).fetchone()["id"]
    plan = due_sources(db)
    if plan:
        start = time.monotonic()
        store(db, run, plan, fetch(plan), start)
    print(
        db.execute(
            """update scrape_runs set completed_at=now(),status=case when sources_failed>0 then 'DEGRADED' else 'OK' end where id=%s returning status,sources_attempted,sources_failed,jobs_inserted,jobs_updated""",
            (run,),
        ).fetchone()
    )
