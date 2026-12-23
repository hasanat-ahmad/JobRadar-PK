import os

import psycopg
import pytest
from psycopg.rows import dict_row

from jobradar.config import config
from jobradar.storage import expire, save


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_db():
    with psycopg.connect(row_factory=dict_row) as db:
        c = config("sources")[0]
        db.execute("set role radar_ingest")
        sid = db.execute(
            "insert into sources(name) values('test') returning id"
        ).fetchone()["id"]
        raw = dict(
            company="x'; drop table jobs; --",
            location="Pakistan",
            title="Flutter Developer",
            external_id="1",
            apply_url="https://himalayas.app/test",
        )
        assert save(db, c, sid, raw) == 1
        assert save(db, c, sid, raw) == 2
        db.execute("update jobs set expires_at=now()")
        expire(db)
        assert db.execute("select status from jobs").fetchone()["status"] == "EXPIRED"
        db.execute("reset role")
        for table in ("jobs", "job_sources", "notification_events"):
            assert len(db.execute("select * from " + table).fetchall()) == 1


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_sync(monkeypatch):
    import json
    import subprocess

    import httpx

    from jobradar.discovery import expand
    from jobradar.notifications import deliver
    from jobradar.sync import sync

    cfg = [source for source in config("sources") if source["approved"]]
    live = os.environ.get("LIVE_CHECK") == "1"
    if not live:
        raw = dict(
            company="Test",
            location="Pakistan",
            title="Flutter Internship",
            external_id="another",
            expires_at="2099-12-31T23:59:00Z",
            apply_url="https://himalayas.app/companies/test/jobs/id",
        )

        def fake(*args, **kwargs):
            assert "DATABASE_URL" not in kwargs["env"]
            return subprocess.CompletedProcess(
                [],
                0,
                stdout=json.dumps(dict(name=cfg[0]["name"], jobs=[raw], total=1))
                + "\n"
                + json.dumps(dict(name=cfg[1]["name"], error="TIMEOUT")),
            )

        monkeypatch.setattr(subprocess, "run", fake)
    with psycopg.connect(row_factory=dict_row, autocommit=True) as db:
        db.execute("set role radar_ingest")
        sync(db)
        expand(db)
        db.execute("reset role")
        run = db.execute(
            "select * from scrape_runs order by started_at desc limit 1"
        ).fetchone()
        print(
            db.execute(
                "select name,job_count,consecutive_failures from sources where enabled order by name"
            ).fetchall()
        )
        assert run["sources_succeeded"] == (len(cfg) if live else 1)
        assert run["jobs_inserted"] > 0
        db.execute("set role authenticated")
        db.execute(
            "select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',false)"
        )
        assert db.execute("select authorized() ok").fetchone()["ok"]
        n = db.execute("select active from overview").fetchone()["active"]
        assert n == run["jobs_inserted"]
        jid = db.execute("select id from listings limit 1").fetchone()["id"]
        db.execute("insert into saved_jobs(job_id) values(%s)", (jid,))
        db.execute(
            "insert into applications(job_id,application_status,notes) values(%s,'APPLIED','private')",
            (jid,),
        )
        db.execute(
            "insert into device_tokens(token,platform) values(repeat('a',30),'android')"
        )
        db.execute(
            "select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000002',false)"
        )
        assert not db.execute(
            "select from listings where saved or notes is not null"
        ).fetchall()
        assert not db.execute("select from device_tokens").fetchall()
        db.execute("reset role")
        db.execute("set role radar_push")
        with httpx.Client(
            transport=httpx.MockTransport(lambda _: httpx.Response(200))
        ) as client:
            deliver(db, client, "https://example.org", "mock")
        assert db.execute(
            "select count(*) n from notification_events where delivery_status='SENT'"
        ).fetchone()["n"] == min(n, 20)
        db.execute("reset role")
        db.execute("set role authenticated")
        db.execute("select delete_self()")
        assert not db.execute("select authorized() ok").fetchone()["ok"]
        assert not db.execute("select from listings").fetchall()


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_snapshot_and_outage():
    from jobradar.storage import record

    with psycopg.connect(row_factory=dict_row, autocommit=True) as db:
        db.execute("set role radar_ingest")
        c = {
            "name": "Snapshot",
            "url": "https://example.org",
            "kind": "company",
            "complete_snapshot": True,
        }
        sid = db.execute(
            "insert into sources(name) values('Snapshot') returning id"
        ).fetchone()["id"]
        run = db.execute(
            "insert into scrape_runs(status) values('RUNNING') returning id"
        ).fetchone()["id"]
        raw = {
            "company": "Fixture",
            "title": "Android Developer",
            "external_id": "fixture",
            "location": "Pakistan",
            "apply_url": "https://example.org/job",
        }

        def submit(data):
            with db.transaction():
                record(db, run, c, sid, data, 1)
            return db.execute(
                "select status from jobs where attribution='Snapshot'"
            ).fetchone()["status"]

        assert submit({"jobs": [raw], "total": 1}) == "ACTIVE"
        assert submit({"jobs": [], "unchanged": True, "total": 0}) == "ACTIVE"
        for _ in range(4):
            assert submit({"error": "TIMEOUT"}) == "ACTIVE"
        for status in ("POSSIBLY_EXPIRED", "POSSIBLY_EXPIRED", "EXPIRED"):
            assert submit({"jobs": [], "total": 1}) == status
        assert submit({"jobs": [raw], "total": 1}) == "ACTIVE"
        db.execute("reset role")


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_timeout_keeps_completed_sources(monkeypatch):
    import json
    import subprocess

    from jobradar.sync import sync

    source = config("sources")[0]["name"]
    output = json.dumps(dict(name=source, jobs=[], unchanged=True, total=0))

    def timeout(*args, **kwargs):
        raise subprocess.TimeoutExpired(
            "fetch", 125, output=(output + '\n{"unfinished":').encode()
        )

    monkeypatch.setattr(subprocess, "run", timeout)
    with psycopg.connect(row_factory=dict_row, autocommit=True) as db:
        db.execute("set role radar_ingest")
        db.execute("update sources set last_attempt_at=null where enabled")
        sync(db)
        result = db.execute(
            "select sources_succeeded,sources_failed,status from scrape_runs order by started_at desc limit 1"
        ).fetchone()
        assert result["status"] == "DEGRADED"
        assert result["sources_succeeded"] == 1
        assert (
            result["sources_failed"]
            == sum(source["approved"] for source in config("sources")) - 1
        )


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_due_sources_retry_and_slack():
    from jobradar.sync import due_sources

    with psycopg.connect(row_factory=dict_row) as db:
        db.execute("set role radar_ingest")
        due_sources(db)
        run = db.execute(
            "insert into scrape_runs(status) values('RUNNING') returning id"
        ).fetchone()["id"]

        def due(name, minutes, failures=0, error=None):
            sid = db.execute(
                """update sources set last_attempt_at=now()-make_interval(mins=>%s),
                consecutive_failures=%s where name=%s returning id""",
                (minutes, failures, name),
            ).fetchone()["id"]
            db.execute(
                """insert into source_run_logs(scrape_run_id,source_id,status,sanitized_error_message)
                values(%s,%s,%s,%s)""",
                (run, sid, "FAILED" if error else "OK", error),
            )
            return name in due_sources(db)

        two_hourly, daily = "Himalayas ML", "Himalayas iOS"
        assert due(two_hourly, 119)
        assert not due(two_hourly, 105)
        assert not due(daily, 121)
        assert due(daily, 1439)
        assert due(daily, 121, 1, "TIMEOUT")
        assert not due(daily, 60, 1, "TIMEOUT")
        for refusal in ("RATE_LIMITED", "ACCESS_DENIED"):
            assert not due(daily, 121, 1, refusal)
        assert not due(two_hourly, 600, 3, "TIMEOUT")
        db.rollback()


@pytest.mark.skipif(os.getenv("JR_TEST_DB") != "1", reason="requires isolated postgres")
def test_delivery_uses_current_preferences():
    import httpx

    from jobradar.notifications import deliver

    uid = "00000000-0000-4000-8000-000000000091"
    with psycopg.connect(row_factory=dict_row) as db:
        db.execute(
            "insert into auth.users(id,email,email_confirmed_at) values(%s,'fixture@example.org',now())",
            (uid,),
        )
        # Self-service membership may already be derived by the Auth trigger.
        db.execute(
            "insert into radar.members values(%s) on conflict do nothing", (uid,)
        )
        db.execute(
            "insert into user_preferences(user_id,notification_enabled) values(%s,true)",
            (uid,),
        )
        db.execute(
            "insert into device_tokens(user_id,token,platform) values(%s,repeat('p',30),'android')",
            (uid,),
        )
        db.execute("delete from device_tokens where user_id<>%s", (uid,))
        db.execute("set role radar_ingest")
        sid = db.execute(
            "insert into sources(name) values('Preference test') returning id"
        ).fetchone()["id"]
        cfg = dict(name="Preference test", url="https://example.org", kind="board")
        save(
            db,
            cfg,
            sid,
            dict(
                title="Flutter Developer",
                company="Fixture",
                location="Pakistan",
                external_id="current-preference",
                apply_url="https://example.org/preference",
            ),
        )
        db.execute("reset role")
        db.execute(
            "update user_preferences set preferred_categories=array['AI_ML'] where user_id=%s",
            (uid,),
        )
        db.execute("set role radar_push")
        seen = []

        def send(request):
            seen.append(request)
            return httpx.Response(200)

        with httpx.Client(transport=httpx.MockTransport(send)) as client:
            deliver(db, client, "https://example.org", "mock")
        assert not seen
        db.execute("reset role")
        db.execute(
            "update user_preferences set preferred_categories=array['MOBILE_DEVELOPMENT'] where user_id=%s",
            (uid,),
        )
        db.execute("set role radar_push")
        with httpx.Client(transport=httpx.MockTransport(send)) as client:
            deliver(db, client, "https://example.org", "mock")
        assert len(seen) == 1
        db.execute("reset role")
        db.rollback()
