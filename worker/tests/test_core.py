import asyncio

import pytest

from jobradar.classification import classify
from jobradar.cli import code
from jobradar.config import config
from jobradar.deduplication import similar
from jobradar.discovery import queries
from jobradar.pipeline import process
from jobradar.security import Network, Rejected, host, public
from jobradar.sources import ATS, Board, Company, Feed, Manual


@pytest.mark.parametrize(
    "url",
    [
        "http://x.com",
        "https://localhost",
        "https://user@x.com",
        "https://127.1",
        "https://0x7f000001",
        "file:///tmp",
        "https://foo.com:8443",
        "https://[::1]",
        "https://a.internal",
        "https://169.254.169.254",
        "https://x.com/%0a",
        "https://x.com\\@evil.com",
        "javascript:alert(1)",
    ],
)
def test_host(url):
    with pytest.raises(ValueError):
        host(url)


@pytest.mark.parametrize(
    "ip",
    [
        "127.0.0.1",
        "169.254.169.254",
        "::1",
        "::ffff:127.0.0.1",
        "10.0.0.4",
        "224.0.0.1",
        "::",
        "fd00::1",
        "2002:7f00:1::",
        "100.64.0.1",
    ],
)
def test_ip(ip):
    assert not public(ip)


@pytest.mark.parametrize(
    "t,c",
    [
        ("Flutter intern", "MOBILE_DEVELOPMENT"),
        ("NLP AI engineer", "AI_ML"),
        ("Android AI engineer", "BOTH"),
        ("mobile repair", "IRRELEVANT"),
        ("AI marketing", "IRRELEVANT"),
        ("data entry", "IRRELEVANT"),
        ("Manager", "UNCERTAIN"),
    ],
)
def test_class(t, c):
    assert classify(t, "")[0] == c


def test_pipeline():
    raw = dict(
        title="Junior Flutter Developer",
        company="X",
        external_id="1",
        location="Pakistan",
        description="<script>bad</script>Python 2-4 years experience "
        + "flutter " * 30,
        apply_url="https://x.com/z?utm_source=api",
        salary_min=2,
        expires_at=1234567890,
    )
    j = process(raw, {"x.com"})
    assert (
        j["priority"] == 1 and j["maximum_experience"] == 4 and j["status"] == "EXPIRED"
    )
    assert (
        "Python" in j["skills"]
        and "bad" not in j["description"]
        and j["salary_min"] == 2
        and j["posted_at"] is None
    )
    assert similar(j, j) and not similar(j, dict(j, location="Karachi"))
    assert process(dict(raw, location="Australia"), {"x.com"}) is None
    with pytest.raises(Rejected):
        process(raw, {"y.com"})
    assert (
        code(Rejected()) == "SECURITY_REJECTION" and code(TimeoutError()) == "TIMEOUT"
    )
    assert "Flutter" in next(queries())


def test_formats():
    c = dict(url="https://x.com", company="X", approved=True, payload="[]")
    for cls, body in [
        (
            Company,
            '<script type="application/ld+json">{"@type":"JobPosting","title":"Flutter","url":"/job"}</script>',
        ),
        (ATS, '{"jobs":[{"title":"Flutter","absolute_url":"https://x.com/job"}]}'),
        (
            Feed,
            "<rss><channel><item><title>Flutter</title><link>https://x.com/job</link></item></channel></rss>",
        ),
    ]:
        a = cls(c, Network())
        assert a.normalize(a.parse(body)[0])["apply_url"] == "https://x.com/job"
    assert asyncio.run(Manual(c, Network()).fetch_jobs()) == []
    assert Company(c, Network()).parse("<html/>") == []
    with pytest.raises(ValueError):
        Board(c, Network()).parse("!")
    n = Network()
    n.left = 0
    with pytest.raises(ValueError, match="QUOTA"):
        asyncio.run(n.get(c["url"], {"x.com"}, {}))
    assert not asyncio.run(Board(config("sources")[0], n).health_check())


def test_more_boards():
    from jobradar.sources import Arbeitnow, RemoteOK

    r = RemoteOK(config("sources")[2], Network())
    raw = r.normalize(
        r.parse(
            '[{"legal":"credit"},{"id":9,"position":"Flutter Developer","company":"Example","url":"https://remoteOK.com/job","location":"Worldwide"}]'
        )[0]
    )
    assert process(raw, r.allowed) is None
    a = Arbeitnow(config("sources")[3], Network())
    j = a.normalize(
        a.parse(
            '{"data":[{"title":"ML engineer","company_name":"Example","url":"https://www.arbeitnow.com/job","slug":"1","location":"Lahore, Pakistan"}]}'
        )[0]
    )
    assert process(j, a.allowed)["category"] == "AI_ML"


def test_usage_gate(monkeypatch):
    from jobradar.database import connection

    monkeypatch.setenv("DATABASE_URL", "postgresql://example.org/local")
    for value in ["nan", "3000", "-1"]:
        monkeypatch.setenv("EGRESS_MB", value)
        with pytest.raises(ValueError, match="QUOTA"):
            connection("radar_ingest")


def test_rate_and_validation():
    import httpx

    assert code(httpx.ConnectTimeout("timeout")) == "TIMEOUT"
    assert code(ValueError("QUOTA_EXCEEDED")) == "QUOTA_EXCEEDED"
    assert code(ValueError()) == "PARSING_ERROR"
    raw = dict(
        title="Application Developer",
        company="X",
        external_id="1",
        location="Pakistan",
        description="Android Flutter",
        apply_url="https://x.com/z",
    )
    assert process(raw, {"x.com"})["category"] == "MOBILE_DEVELOPMENT"
    with pytest.raises(ValueError):
        process(dict(raw, posted_at="2026-01-01"), {"x.com"})
    with pytest.raises(ValueError):
        process(dict(raw, salary_min=500, salary_max=1), {"x.com"})
    assert process(dict(raw, title="Sales"), {"x.com"}) is None


@pytest.mark.parametrize(
    "title,level,employment,expected,priority",
    [
        ("International Flutter Developer", None, None, None, 2),
        ("Android Engineer, Internal Tools", "Mid-level", None, "Mid", 2),
        ("Senior ML Engineer", "Entry-level", None, "Senior", 2),
        ("iOS Developer", "Entry-level", "Internship", "Internship", 0),
        ("Jr. Kotlin Developer", None, None, "Junior", 1),
        ("Flutter Trainee", "Entry-level", None, "Internship", 0),
        ("Data Scientist", "Senior", None, "Senior", 2),
        ("Graduate AI Engineer", None, None, "Junior", 1),
    ],
)
def test_experience_priority(title, level, employment, expected, priority):
    job = process(
        {
            "title": title,
            "company": "Fixture",
            "location": "Pakistan",
            "external_id": "1",
            "apply_url": "https://example.org/apply",
            "employment_type": employment,
            "experience_level": level,
        },
        {"example.org"},
    )
    assert (job["experience_level"], job["priority"]) == (expected, priority)


def test_internal_is_not_an_internship_role():
    assert classify("Internal auditor", "Python Flutter Android")[0] == "UNCERTAIN"
