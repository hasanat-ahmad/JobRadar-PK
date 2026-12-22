import hashlib
import json
from abc import ABC, abstractmethod
from xml.etree.ElementTree import Element, tostring

from .security import Network, host


class BaseJobSource(ABC):
    def __init__(self, cfg, net: Network):
        self.cfg = cfg
        self.net = net
        self.allowed = {host(cfg["url"]), *cfg.get("apply_hosts", [])}
        self.validators: dict = {}
        self.invalid = 0
        self.quarantine: list[dict[str, str]] = []

    # HTML cannot prove an empty job list without a source-specific marker.
    allows_empty = False

    def reject(self, raw, stage):
        self.invalid += 1
        if len(self.quarantine) >= 10:
            return
        # Only a fingerprint and the failed stage may cross into diagnostics.
        encoded = (
            tostring(raw, encoding="utf-8")
            if isinstance(raw, Element)
            else json.dumps(raw, sort_keys=True, ensure_ascii=True).encode()
        )
        self.quarantine.append(
            {"stage": stage, "fingerprint": hashlib.sha256(encoded).hexdigest()}
        )

    async def fetch_jobs(self, headers=None):
        if self.cfg.get("approved") is not True:
            raise PermissionError
        body, self.validators = await self.net.get(
            self.cfg["url"], {host(self.cfg["url"])}, headers or {}
        )
        if body is None:
            return None
        jobs = self.parse(body)
        if not isinstance(jobs, list) or (not jobs and not self.allows_empty):
            raise ValueError("PARSING_ERROR")
        result = []
        for raw in jobs[:100]:
            try:
                result.append(self.normalize(raw))
            except (ValueError, KeyError, TypeError, AttributeError):
                self.reject(raw, "normalize")
        if jobs and not result:
            raise ValueError("PARSING_ERROR")
        return result

    @abstractmethod
    def parse(self, body): ...
    @abstractmethod
    def normalize(self, raw_job): ...
    async def health_check(self):
        try:
            await self.fetch_jobs()
            return True
        except Exception:
            return False


class Board(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        return json.loads(body)["jobs"]

    def normalize(self, r):
        loc = r["locationRestrictions"]
        if not isinstance(loc, list) or "Pakistan" not in loc:
            raise ValueError
        return dict(
            title=r["title"],
            company=r["companyName"],
            location="Pakistan",
            description=r.get("description"),
            apply_url=r["applicationLink"],
            external_id=r["guid"],
            posted_at=r.get("pubDate"),
            expires_at=r["expiryDate"],
            salary_min=r.get("minSalary"),
            salary_max=r.get("maxSalary"),
            salary_currency=r.get("currency"),
            salary_period=r.get("salaryPeriod"),
            work_mode="Remote",
            employment_type=r.get("employmentType"),
            experience_level=next(iter(r.get("seniority") or []), None),
        )


class ATS(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        d = json.loads(body)
        if isinstance(d, list):
            return d
        return d.get("jobs", d.get("content", d.get("offers")))

    def normalize(self, r):
        loc = (
            r.get("location")
            or r.get("categories", {}).get("location")
            or r.get("city")
        )
        if isinstance(loc, dict):
            loc = loc.get("name") or loc.get("city")
        url = (
            r.get("absolute_url")
            or r.get("hostedUrl")
            or r.get("jobUrl")
            or r.get("careers_url")
            or r.get("postingUrl")
        )
        if not url:
            raise ValueError
        return dict(
            title=r.get("title") or r.get("text") or r.get("name"),
            company=self.cfg["company"],
            description=r.get("descriptionPlain")
            or r.get("content")
            or r.get("description"),
            external_id=str(r.get("id") or url),
            location=loc,
            apply_url=url,
            posted_at=r.get("publishedAt")
            or r.get("releasedDate")
            or r.get("createdAt"),
        )


class Company(BaseJobSource):
    def parse(self, body):
        from bs4 import BeautifulSoup

        soup = BeautifulSoup(body, "lxml")
        rows: list[dict] = []
        for tag in soup.select('script[type="application/ld+json"]'):
            try:
                d = json.loads(tag.get_text())
                nodes = d if isinstance(d, list) else d.get("@graph", [d])
                if not isinstance(nodes, list):
                    raise ValueError("Invalid JSON-LD graph")
                for node in nodes:
                    if not isinstance(node, dict):
                        self.reject(node, "normalize")
                    elif node.get("@type") == "JobPosting":
                        rows.append(node)
            except (ValueError, TypeError, AttributeError):
                self.reject(tag.get_text(), "normalize")
        if not rows and "selector" in self.cfg:
            for a in soup.select(self.cfg["selector"]):
                rows.append({"title": a.get_text(), "url": a["href"]})
        return rows

    def normalize(self, r):
        from urllib.parse import urljoin

        address = (r.get("jobLocation") or {}).get("address", {})
        url = urljoin(self.cfg["url"], r.get("url") or self.cfg["url"])
        return dict(
            title=r["title"],
            company=self.cfg["company"],
            description=r.get("description"),
            location=address.get("addressLocality"),
            apply_url=url,
            external_id=url,
            posted_at=r.get("datePosted"),
            expires_at=r.get("validThrough"),
        )


class Feed(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        from defusedxml import ElementTree

        root = ElementTree.fromstring(body, forbid_dtd=True)
        if root.tag.rsplit("}", 1)[-1] not in ("rss", "feed"):
            raise ValueError("PARSING_ERROR")
        if root.tag == "rss" and root.find("channel") is None:
            raise ValueError("PARSING_ERROR")
        return root.findall(".//item") + root.findall(".//{*}entry")

    def normalize(self, r):
        link = r.find("{*}link")
        if link is None:
            raise ValueError("Missing link")
        url = link.get("href") or link.text
        if not url:
            raise ValueError("Missing URL")
        return dict(
            title=r.findtext("{*}title"),
            company=self.cfg["company"],
            description=r.findtext("{*}description") or r.findtext("{*}summary"),
            apply_url=url,
            external_id=r.findtext("{*}guid") or url,
            location=self.cfg.get("location"),
        )


class Manual(BaseJobSource):
    async def fetch_jobs(self, headers=None):
        if not self.cfg.get("approved"):
            raise PermissionError
        return self.parse(self.cfg["payload"])

    def parse(self, body):
        return json.loads(body)

    def normalize(self, raw_job):
        return raw_job


ADAPTERS: dict[str, type[BaseJobSource]] = {
    "board": Board,
    "company": Company,
    "ats": ATS,
    "feed": Feed,
    "manual": Manual,
}


class RemoteOK(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        rows = json.loads(body)
        if not rows[0].get("legal"):
            raise ValueError
        return rows[1:]

    def normalize(self, r):
        from urllib.parse import urlsplit

        p = urlsplit(r["url"])
        if p.netloc.lower() != "remoteok.com":
            raise ValueError
        return dict(
            title=r["position"],
            company=r["company"],
            location=r.get("location"),
            description=r.get("description"),
            apply_url=p._replace(netloc="remoteok.com").geturl(),
            external_id=str(r["id"]),
            posted_at=r.get("date"),
            salary_min=r.get("salary_min") or None,
            salary_max=r.get("salary_max") or None,
            work_mode="Remote",
        )


class Arbeitnow(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        return json.loads(body)["data"]

    def normalize(self, r):
        return dict(
            title=r["title"],
            company=r["company_name"],
            location=r.get("location"),
            description=r.get("description"),
            apply_url=r["url"],
            external_id=r["slug"],
            posted_at=r.get("created_at"),
            work_mode="Remote" if r.get("remote") else None,
        )


ADAPTERS.update(remoteok=RemoteOK, arbeitnow=Arbeitnow)
