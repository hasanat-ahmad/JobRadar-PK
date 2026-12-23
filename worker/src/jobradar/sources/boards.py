"""Public job board APIs."""

import json
from urllib.parse import urlsplit

from .base import BaseJobSource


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


class RemoteOK(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        rows = json.loads(body)
        if not rows[0].get("legal"):
            raise ValueError
        return rows[1:]

    def normalize(self, r):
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
