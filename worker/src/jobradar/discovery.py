from itertools import product
from typing import Protocol
from urllib.parse import urlsplit

import httpx
from defusedxml import ElementTree

from .config import config
from .security import Network, Rejected, host


def queries():
    d = config("discovery")
    for parts in product(
        *(d[k] for k in ("levels", "roles", "cities", "types", "modes"))
    ):
        yield " ".join(parts) + " Pakistan"


class Provider(Protocol):
    async def candidates(self) -> list[str]: ...


class Sitemap:
    def __init__(self, url, net):
        self.url = url
        self.net = net

    async def candidates(self):
        body, _ = await self.net.get(self.url, {host(self.url)}, {})
        tree = ElementTree.fromstring(body, forbid_dtd=True)
        return [e.text for e in tree.findall(".//{*}loc") if e.text][:100]


def pending(db, urls):
    for url in urls[:100]:
        try:
            host(url)
        except (ValueError, Rejected):
            continue
        if "?" not in url:
            db.execute(
                "insert into radar.pending(url) values(%s) on conflict do nothing",
                (url,),
            )


async def discover():
    net = Network()
    for url in config("discovery").get("approved_sitemaps", []):
        try:
            for link in await Sitemap(url, net).candidates():
                print(link)
        except (ValueError, OSError, httpx.HTTPError):
            continue


def expand(db):
    db.execute("""insert into radar.pending(url) select distinct 'https://himalayas.app/companies/'||split_part(canonical_url,'/',5)
 from jobs where canonical_url ~ '^https://himalayas.app/companies/[a-z0-9-]+/jobs/' on conflict do nothing""")
    pending(db, config("discovery").get("submitted", []))
    for c in config("companies"):
        db.execute(
            "insert into companies(name,normalized_name) values(%s,%s) on conflict do nothing",
            (c["name"], c["name"].casefold()),
        )
        if c.get("pk_evidence"):
            db.execute(
                "update companies set official_website=%s,country='Pakistan',verification_status='PK_PRESENCE' where normalized_name=%s",
                (
                    "https://" + urlsplit(c["pk_evidence"]).hostname,
                    c["name"].casefold(),
                ),
            )
        db.execute(
            "insert into sources(name,source_type) values(%s,'company') on conflict do nothing",
            (c["name"],),
        )
