import asyncio
from unittest.mock import AsyncMock

import pytest

from jobradar.security import Network
from jobradar.sources import ATS, Board, Company, Feed, RemoteOK


def adapter(cls, body):
    net = Network()
    net.get = AsyncMock(return_value=(body, {}))
    return cls(
        dict(url="https://example.org/jobs", company="Example", approved=True), net
    )


@pytest.mark.parametrize(
    "cls,body",
    [
        (Board, '{"jobs":[]}'),
        (ATS, '{"jobs":[]}'),
        (RemoteOK, '[{"legal":"credit"}]'),
        (Feed, "<rss><channel/></rss>"),
        (Feed, '<feed xmlns="http://www.w3.org/2005/Atom"/>'),
    ],
)
def test_valid_empty_feed_is_success(cls, body):
    a = adapter(cls, body)
    assert asyncio.run(a.fetch_jobs()) == []
    assert asyncio.run(a.health_check())
    assert a.invalid == 0


@pytest.mark.parametrize(
    "cls,body",
    [
        (Company, "<html>Unexpected page</html>"),
        (Feed, "<html/>"),
        (Feed, "<rss/>"),
        (ATS, '{"unexpected":[]}'),
        (Board, '{"jobs":[null]}'),
    ],
)
def test_unrecognized_or_entirely_invalid_feeds_fail_closed(cls, body):
    a = adapter(cls, body)
    with pytest.raises(ValueError):
        asyncio.run(a.fetch_jobs())


def test_malformed_rss_record_does_not_discard_valid_record():
    a = adapter(
        Feed,
        "<rss><channel><item><title>Invalid</title></item>"
        "<item><title>Flutter Engineer</title>"
        "<link>https://example.org/job</link></item></channel></rss>",
    )
    jobs = asyncio.run(a.fetch_jobs())
    assert len(jobs) == 1
    assert jobs[0]["title"] == "Flutter Engineer"
    assert a.invalid == 1
    assert len(a.quarantine[0]["fingerprint"]) == 64
    assert "Invalid" not in str(a.quarantine)


def test_malformed_json_ld_block_is_isolated():
    a = adapter(
        Company,
        '<script type="application/ld+json">bad JSON</script>'
        '<script type="application/ld+json">'
        '{"@type":"JobPosting","title":"Flutter Developer","url":"/job"}'
        "</script>",
    )
    jobs = asyncio.run(a.fetch_jobs())
    assert len(jobs) == 1 and a.invalid == 1
    assert jobs[0]["apply_url"] == "https://example.org/job"
