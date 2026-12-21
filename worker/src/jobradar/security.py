import asyncio
import ipaddress
import re
import socket
import ssl
from urllib.parse import unquote, urljoin, urlsplit

import httpx
from tenacity import (
    AsyncRetrying,
    retry_if_exception_type,
    stop_after_attempt,
    wait_random_exponential,
)

from .config import LIMIT


class Rejected(ValueError):
    pass


def host(url: str, allowed: set[str] | None = None) -> str:
    if (
        not url.isascii()
        or " " in url
        or len(url) > 2048
        or re.search(r"[\x00-\x1f\\#\x7f]", unquote(url))
    ):
        raise Rejected
    p = urlsplit(url)
    name = p.hostname or ""
    if (
        p.scheme != "https"
        or p.netloc != name
        or not re.fullmatch(r"(?:[a-z0-9][a-z0-9-]{0,62}\.)+[a-z]{2,63}", name)
        or name.endswith(
            (".local", ".internal", ".localhost", ".home", ".arpa", ".lan")
        )
        or (allowed is not None and name not in allowed)
    ):
        raise Rejected
    return name


def public(ip: str) -> bool:
    a = ipaddress.ip_address(ip)
    return (
        a.is_global
        and not (
            a.is_multicast
            or a.is_reserved
            or a.is_unspecified
            or a.is_loopback
            or a.is_link_local
        )
        and (
            a.version == 4
            or (
                a in ipaddress.ip_network("2000::/3")
                and a not in ipaddress.ip_network("2002::/16")
            )
        )
    )


async def resolve(name: str) -> str:
    addresses = await asyncio.get_running_loop().getaddrinfo(
        name, 443, type=socket.SOCK_STREAM
    )
    ips = [str(a[4][0]) for a in addresses]
    if not ips or not all(public(i) for i in ips):
        raise Rejected
    return ips[0]


class Network:
    def __init__(self):
        self.left = LIMIT["requests"]
        self.count: dict[str, int] = {}

    async def get(self, url: str, allowed: set[str], headers: dict[str, str]):
        key = url
        async with httpx.AsyncClient(
            trust_env=False,
            verify=ssl.create_default_context(),
            timeout=10,
            limits=httpx.Limits(max_connections=1),
        ) as client:
            for _ in range(3):
                name = host(url, allowed)
                async for attempt in AsyncRetrying(
                    stop=stop_after_attempt(2),
                    wait=wait_random_exponential(min=1, max=3),
                    retry=retry_if_exception_type(
                        (httpx.TransportError, socket.gaierror)
                    ),
                    reraise=True,
                ):
                    with attempt:
                        if (
                            self.left <= 0
                            or self.count.get(key, 0) >= LIMIT["per_source"]
                        ):
                            raise ValueError("QUOTA_EXCEEDED")
                        self.left -= 1
                        self.count[key] = self.count.get(key, 0) + 1
                        await asyncio.sleep(1.1)
                        ip = await resolve(name)
                        pinned = httpx.URL(url).copy_with(host=ip)
                        async with client.stream(
                            "GET",
                            pinned,
                            headers={
                                **headers,
                                "host": name,
                                "accept-encoding": "identity",
                                "connection": "close",
                                "user-agent": "JobRadarPK/0.1 personal job reader",
                            },
                            extensions={"sni_hostname": name},
                        ) as r:
                            peer = r.extensions["network_stream"].get_extra_info(
                                "server_addr"
                            )
                            if not peer or ipaddress.ip_address(
                                peer[0]
                            ) != ipaddress.ip_address(ip):
                                raise Rejected
                            if r.status_code == 304:
                                return None, {}
                            if r.is_redirect:
                                url = urljoin(url, r.headers["location"])
                                host(url, allowed)
                                headers = {}
                                break
                            r.raise_for_status()
                            if r.headers.get(
                                "content-encoding", "identity"
                            ) != "identity" or r.headers.get("content-type", "").split(
                                ";"
                            )[0].lower() not in (
                                "application/json",
                                "application/xml",
                                "text/xml",
                                "text/html",
                                "application/rss+xml",
                                "application/atom+xml",
                            ):
                                raise Rejected
                            buf = bytearray()
                            async for chunk in r.aiter_raw():
                                if len(buf) + len(chunk) > LIMIT["body_bytes"]:
                                    raise Rejected
                                buf.extend(chunk)
                            return bytes(buf).decode("utf8"), {
                                k: r.headers.get(k) for k in ("etag", "last-modified")
                            }
        raise Rejected
