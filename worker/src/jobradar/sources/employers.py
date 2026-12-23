"""Employer career pages and applicant tracking systems."""

import json
from urllib.parse import urljoin

from bs4 import BeautifulSoup

from .base import BaseJobSource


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
