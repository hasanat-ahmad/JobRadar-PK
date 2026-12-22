import asyncio
import json
from unittest.mock import AsyncMock

import httpx
import pytest

from jobradar import cli, security
from jobradar.config import ROOT, config
from jobradar.discovery import Sitemap
from jobradar.notifications import send
from jobradar.security import Network, Rejected
from jobradar.sources import Board


class Peer:
    def __init__(self, ip):
        self.ip = ip

    def get_extra_info(self, k):
        return self.ip, 443


class Body(httpx.AsyncByteStream):
    async def __aiter__(self):
        yield b"{}"


@pytest.mark.parametrize(
    "case",
    [
        "ok",
        "redirect",
        "bad_redirect",
        "rebind",
        "oversize",
        "gzip",
        "html_type",
        "timeout",
        "unchanged",
        "rate",
        "retry",
    ],
)
def test_secure_transport(case, monkeypatch):
    calls = []

    async def handler(request):
        calls.append(request)
        assert request.url.host == "1.1.1.1" and request.headers["host"] == "x.com"
        if case == "timeout" or case == "retry" and len(calls) == 1:
            raise httpx.ReadTimeout("no")
        status = 200
        h = {"content-type": "application/json"}
        if "redirect" in case and len(calls) == 1:
            status = 302
            h["location"] = "https://127.0.0.1/" if case == "bad_redirect" else "/new"
        if case == "unchanged":
            status = 304
        if case == "gzip":
            h["content-encoding"] = "gzip"
        if case == "html_type":
            h["content-type"] = "application/octet-stream"
        if case == "rate":
            status = 429
        return httpx.Response(
            status,
            stream=Body(),
            headers=h,
            extensions={
                "network_stream": Peer("10.0.0.1" if case == "rebind" else "1.1.1.1")
            },
        )

    old = httpx.AsyncClient
    monkeypatch.setattr(
        httpx, "AsyncClient", lambda **kw: old(transport=httpx.MockTransport(handler))
    )
    monkeypatch.setattr(security, "resolve", AsyncMock(return_value="1.1.1.1"))
    monkeypatch.setattr(asyncio, "sleep", AsyncMock())
    if case == "oversize":
        monkeypatch.setitem(security.LIMIT, "body_bytes", 1)
    coro = Network().get("https://x.com", {"x.com"}, {})
    if case in ("ok", "redirect", "retry", "unchanged"):
        assert asyncio.run(coro)[0] == (None if case == "unchanged" else "{}")
    elif case == "timeout":
        with pytest.raises(httpx.ReadTimeout):
            asyncio.run(coro)
        assert len(calls) == 2
    elif case == "rate":
        with pytest.raises(httpx.HTTPStatusError) as e:
            asyncio.run(coro)
        assert cli.code(e.value) == "RATE_LIMITED"
    else:
        with pytest.raises(Rejected):
            asyncio.run(coro)


def test_dns(monkeypatch):
    async def check():
        loop = asyncio.get_running_loop()
        dns = AsyncMock(return_value=[(0, 0, 0, 0, ("1.1.1.1", 443))])
        monkeypatch.setattr(loop, "getaddrinfo", dns)
        assert await security.resolve("x.com") == "1.1.1.1"
        dns.return_value.append((0, 0, 0, 0, ("127.0.0.1", 443)))
        with pytest.raises(Rejected):
            await security.resolve("x.com")

    asyncio.run(check())


def test_fetch_isolation(monkeypatch, capsys):
    get = AsyncMock(
        side_effect=[
            httpx.ConnectError("connection failed"),
            ((ROOT / "worker/fixtures/board.json").read_text(), {}),
        ]
    )
    monkeypatch.setattr(cli, "config", lambda _: config("sources")[:2])
    monkeypatch.setattr(Network, "get", get)
    asyncio.run(cli.collect())
    a, b = map(json.loads, capsys.readouterr().out.splitlines())
    assert a["error"] == "NETWORK_ERROR" and b["invalid"] == 1 and len(b["jobs"]) == 1
    get.side_effect = [
        ('{"jobs":[]}', {}),
        (None, {}),
        ("<urlset><url><loc>https://x.com</loc></url></urlset>", {}),
    ]
    src = Board(config("sources")[0], Network())
    assert asyncio.run(src.fetch_jobs()) == []
    assert asyncio.run(src.fetch_jobs()) is None
    assert asyncio.run(Sitemap("https://x.com", Network()).candidates()) == [
        "https://x.com"
    ]


@pytest.mark.parametrize(
    "status,result",
    [
        (200, "SENT"),
        (429, "PENDING"),
        (503, "PENDING"),
        (404, "INVALID"),
        (400, "FAILED"),
    ],
)
def test_notification(status, result):
    def handler(req):
        assert set(json.loads(req.content)["message"]["data"]) == {"job_id"}
        return httpx.Response(
            status, json={"error": {"details": [{"errorCode": "UNREGISTERED"}]}}
        )

    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        assert (
            send(client, "https://example.org", "test", {"token": "test", "job_id": 1})
            == result
        )


def test_quarantine_keeps_only_bounded_fingerprints(monkeypatch, capsys):
    from jobradar.database import diagnostic

    body = json.dumps({"jobs": [{"title": "private detail"}] * 12})
    monkeypatch.setattr(cli, "config", lambda _: config("sources")[:1])
    monkeypatch.setattr(Network, "get", AsyncMock(return_value=(body, {})))
    asyncio.run(cli.collect())
    result = json.loads(capsys.readouterr().out)
    assert result["error"] == "PARSING_ERROR" and result["invalid"] == 12
    assert len(result["quarantine"]) == 10
    result["quarantine"][0]["raw"] = "private detail"
    record = diagnostic(result)
    assert "private detail" not in record
    assert len(json.loads(record)["quarantine"][0]["fingerprint"]) == 64


def test_sources_fit_retry_budget():
    from jobradar.config import LIMIT

    sources = [s for s in config("sources") if s.get("approved")]
    assert LIMIT["requests"] >= LIMIT["per_source"]
    assert len(sources) >= LIMIT["requests"] // LIMIT["per_source"]
    assert len(set(s["url"] for s in sources)) == len(sources)
