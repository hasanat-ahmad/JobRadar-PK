"""Public job board APIs."""

import json
from urllib.parse import urlsplit

from .base import BaseJobSource


def open_at_pkt(r):
    """Whether Pakistan's UTC+5 is allowed. No listed offsets means no limit."""
    offsets = r.get("timezoneRestrictions") or []
    return not offsets or 5 in offsets


class Board(BaseJobSource):
    allows_empty = True

    def parse(self, body):
        return json.loads(body)["jobs"]

    def normalize(self, r):
        loc = r.get("locationRestrictions") or []
        if not isinstance(loc, list):
            raise ValueError
        if "Pakistan" in loc:
            location = "Pakistan"
        elif self.cfg.get("worldwide") is True and not loc and open_at_pkt(r):
            # The API documents no restrictions as open to every country.
            location = "Worldwide, including Pakistan"
        elif self.cfg.get("worldwide") is True:
            # Well formed but closed to Pakistan: dropped later, not an error.
            location = ", ".join(loc) or "Worldwide"
        else:
            raise ValueError
        return dict(
            title=r["title"],
            company=r["companyName"],
            location=location,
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
