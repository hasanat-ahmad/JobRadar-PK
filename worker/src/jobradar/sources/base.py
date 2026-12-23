"""Shared fetching, validation and quarantine behaviour for every source."""

import hashlib
import json
from abc import ABC, abstractmethod
from xml.etree.ElementTree import Element, tostring

from ..security import Network, host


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
