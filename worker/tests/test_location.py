import pytest

from jobradar.classification import pakistan_location
from jobradar.config import LIMIT, config
from jobradar.pipeline import process


@pytest.mark.parametrize(
    "location",
    ["Pakistan", "Remote, Pakistan", "Pakistan – Remote", "Karachi, PK", "Remote (PK)"],
)
def test_explicit_location(location):
    assert pakistan_location(location)


@pytest.mark.parametrize(
    "location",
    [
        "Worldwide",
        "Cambridge, UK",
        "PK Consulting",
        "Remote, excluding Pakistan",
        "Anywhere except Pakistan",
        "Not in Pakistan",
        "Pakistan not eligible",
    ],
)
def test_unsupported_or_excluded_location(location):
    assert not pakistan_location(location)


def test_structured_location_not_description():
    raw = {
        "title": "Flutter Engineer",
        "company": "Example",
        "external_id": "1",
        "apply_url": "https://example.org/job",
        "description": "Experience working with Pakistan teams",
    }
    assert process(dict(raw, location="Remote, Pakistan"), {"example.org"})
    assert process(dict(raw, location="Toronto"), {"example.org"}) is None


def test_zero_salary_bound():
    raw = {
        "title": "Flutter Engineer",
        "company": "Example",
        "external_id": "1",
        "apply_url": "https://example.org/job",
        "location": "Pakistan",
        "salary_min": 10,
        "salary_max": 0,
    }
    with pytest.raises(ValueError):
        process(raw, {"example.org"})


def test_daily_search_expansion_preserves_run_budget_and_scope():
    sources = config("sources")
    approved = [source for source in sources if source["approved"]]
    assert LIMIT["requests"] >= LIMIT["per_source"]
    extra = [
        source
        for source in approved
        if source["name"]
        in (
            "Himalayas iOS",
            "Himalayas React Native",
            "Himalayas AI Engineer",
            "Himalayas Data Science",
        )
    ]
    assert len(extra) == 4
    assert all(
        source["interval"] >= 1440
        and source["url"].startswith(
            "https://himalayas.app/jobs/api/search?country=PK&exclude_worldwide=true&"
        )
        for source in extra
    )


def board(**changes):
    import json

    from jobradar.sources import Board

    row = {
        "title": "Flutter Developer",
        "companyName": "Example",
        "applicationLink": "https://example.org/job",
        "guid": "1",
        "expiryDate": 4102444800,
        "locationRestrictions": [],
        "timezoneRestrictions": [],
    }
    cfg = {"url": "https://example.org", "worldwide": changes.pop("worldwide", True)}
    source = Board(cfg, None)
    return source.normalize(
        source.parse(json.dumps({"jobs": [{**row, **changes}]}))[0]
    )["location"]


def test_worldwide_roles_need_an_opted_in_source_and_pakistan_hours():
    assert pakistan_location(board())
    assert pakistan_location(board(timezoneRestrictions=[4, 5]))
    assert board(locationRestrictions=["Pakistan", "India"]) == "Pakistan"
    assert not pakistan_location(board(timezoneRestrictions=[-5, -8]))
    assert not pakistan_location(board(locationRestrictions=["Germany"]))
    for refused in ({"worldwide": False}, {"locationRestrictions": "Worldwide"}):
        with pytest.raises(ValueError):
            board(**refused)


@pytest.mark.parametrize(
    "title",
    [
        "Software Engineer, Physics (AI Task Creation)",
        "AI Evaluators, T2",
        "Ubuntu/Linux User for AI Data Training",
    ],
)
def test_gig_work_is_not_an_ai_job(title):
    from jobradar.classification import classify

    assert classify(title, "machine learning AI LLM")[0] == "IRRELEVANT"


def test_worldwide_searches_run_daily_and_hide_gig_work():
    extra = [source for source in config("sources") if source.get("worldwide")]
    assert len(extra) == 8
    for source in extra:
        assert source["interval"] >= 1440
        assert "country=PK&" in source["url"] and "ai_training=hide" in source["url"]


def test_batches_cover_every_source_oldest_first():
    from datetime import UTC, datetime, timedelta

    from jobradar.sync import batches

    now = datetime.now(UTC)
    names = [source["name"] for source in config("sources")]
    plan = {
        name: ({}, {"last_attempt_at": now - timedelta(hours=index)})
        for index, name in enumerate(names)
    }
    plan[names[0]][1]["last_attempt_at"] = None
    result = batches(plan)
    capacity = LIMIT["requests"] // LIMIT["per_source"]
    assert all(len(batch) <= capacity for batch in result)
    assert [name for batch in result for name in batch] == [
        names[0],
        *reversed(names[1:]),
    ]
    assert batches({}) == []


def test_dns_failure_is_network_error():
    import socket

    from jobradar.cli import code

    assert code(socket.gaierror("DNS unavailable")) == "NETWORK_ERROR"
