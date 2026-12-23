"""RSS and Atom feeds, and operator-supplied listings."""

import json

from defusedxml import ElementTree

from .base import BaseJobSource


class Feed(BaseJobSource):
    allows_empty = True

    def parse(self, body):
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
