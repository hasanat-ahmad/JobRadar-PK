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


def test_bounded_plan_defers_newest_attempts():
    from datetime import UTC, datetime, timedelta

    from jobradar.sync import bounded_plan

    now = datetime.now(UTC)
    names = [source["name"] for source in config("sources")]
    plan = {
        name: ({}, {"last_attempt_at": now - timedelta(hours=index)})
        for index, name in enumerate(names)
    }
    plan[names[0]][1]["last_attempt_at"] = None
    result = bounded_plan(plan)
    capacity = LIMIT["requests"] // LIMIT["per_source"]
    assert len(result) == capacity
    assert list(result)[0] == names[0]
    assert list(result)[1:] == list(reversed(names))[: capacity - 1]
    assert names[1] not in result


def test_dns_failure_is_network_error():
    import socket

    from jobradar.cli import code

    assert code(socket.gaierror("DNS unavailable")) == "NETWORK_ERROR"
