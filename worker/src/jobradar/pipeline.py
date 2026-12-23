"""Turn one raw source record into a clean, classified job."""

import hashlib
import re
import unicodedata
from datetime import UTC, datetime

from bs4 import BeautifulSoup

from .classification import classify, experience, matches, pakistan_location
from .models import Listing
from .security import host


def clean(value):
    soup = BeautifulSoup(str(value)[:100000], "lxml")
    for tag in soup(["script", "style", "iframe", "noscript"]):
        tag.decompose()
    return " ".join(
        "".join(
            c
            for c in unicodedata.normalize("NFKC", soup.get_text(" "))
            if unicodedata.category(c) != "Cf"
        ).split()
    )[:16000]


def process(raw, allowed, verified=False):
    j = Listing.model_validate(
        {
            k: clean(v)
            if isinstance(v, str) and k not in ("apply_url", "external_id")
            else v
            for k, v in raw.items()
        }
    )
    host(j.apply_url, allowed)
    for d in (j.posted_at, j.expires_at):
        if d and d.tzinfo is None:
            raise ValueError("VALIDATION_ERROR")
    if (
        j.salary_min is not None
        and j.salary_max is not None
        and j.salary_max < j.salary_min
    ):
        raise ValueError
    loc = j.location or ""
    # Structured country evidence must be explicit; "PK" embedded in prose is
    # ambiguous, and exclusion phrases must not be interpreted as eligibility.
    pk = pakistan_location(loc)
    if not (verified or pk):
        return None
    desc = j.description or ""
    cat, reasons, score = classify(j.title, desc)
    if score < 0.7:
        return None
    text = j.title + " " + desc
    level = experience(j.title, j.experience_level, j.employment_type)
    years = re.search(
        r"\b(\d{1,2})(?:\s*(?:-|to)\s*(\d{1,2}))?\+? years? (?:of )?experience",
        text,
        re.IGNORECASE,
    )
    return dict(
        j.model_dump(exclude={"experience_level"}),
        experience_level=level,
        priority={"Internship": 0, "Junior": 1}.get(level or "", 2),
        country="Pakistan" if pk else None,
        normalized_title=j.title.casefold(),
        canonical_url=j.apply_url.split("?utm_")[0],
        fingerprint=hashlib.sha256(desc.casefold().encode()).hexdigest(),
        skills=matches("skills", text) + matches("mobile", text) + matches("ai", text),
        category=cat,
        classification_reasons=reasons,
        classification_confidence=score,
        minimum_experience=int(years[1]) if years else None,
        maximum_experience=int(years[2]) if years and years[2] else None,
        status="EXPIRED"
        if j.expires_at and j.expires_at <= datetime.now(UTC)
        else "ACTIVE",
    )
