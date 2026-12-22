import hashlib
import re
import unicodedata
from datetime import UTC, datetime

from bs4 import BeautifulSoup
from pydantic import BaseModel, ConfigDict, Field
from rapidfuzz.fuzz import ratio

from .config import config
from .security import host

K = config("keywords")


class Listing(BaseModel):
    model_config = ConfigDict(str_max_length=20000, allow_inf_nan=False, extra="forbid")
    title: str = Field(min_length=2, max_length=220)
    company: str = Field(min_length=1, max_length=180)
    description: str | None = None
    location: str | None = Field(default=None, max_length=500)
    apply_url: str
    external_id: str = Field(max_length=2048, min_length=1)
    posted_at: datetime | None = None
    expires_at: datetime | None = None
    salary_min: float | None = Field(None, ge=0)
    salary_max: float | None = Field(None, ge=0)
    salary_currency: str | None = Field(None, max_length=10)
    salary_period: str | None = None
    work_mode: str | None = None
    employment_type: str | None = None
    experience_level: str | None = None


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


def matches(group, text):
    return [
        w
        for w in K[group]
        if re.search(r"(?<!\w)" + re.escape(w) + r"(?:s)?(?!\w)", text, re.IGNORECASE)
    ]


def classify(title, description):
    if matches("negative", title):
        return "IRRELEVANT", [], 0.0
    found = [matches(g, title) for g in ("mobile", "ai")]
    confidence = 0.94
    if not any(found) and re.search(
        r"\b(?:engineers?|developers?|scientists?|interns?|internships?|trainees?)\b",
        title,
        re.IGNORECASE,
    ):
        found = [
            m if len(m := matches(g, description[:1500])) >= 2 else []
            for g in ("mobile", "ai")
        ]
        confidence = 0.74
    a, b = found
    return (
        (
            "BOTH"
            if a and b
            else "MOBILE_DEVELOPMENT"
            if a
            else "AI_ML"
            if b
            else "UNCERTAIN"
        ),
        a + b,
        confidence if a or b else 0.0,
    )


LEVEL_RULES = (
    (
        r"\b(?:interns?|internships?|trainees?|apprentices?|apprenticeships?)\b",
        "Internship",
    ),
    (r"\b(?:senior|sr|lead|principal|staff)\b", "Senior"),
    (r"\b(?:junior|jr|entry[ -]level|freshers?|graduates?|new grad)\b", "Junior"),
    (r"\bmid(?:dle)?(?:[ -]level)?\b", "Mid"),
)


def experience(title: str, supplied: str | None, employment: str | None) -> str | None:
    """Use explicit title evidence before board metadata. Avoid substring matches."""
    for text in (title, employment or "", supplied or ""):
        for pattern, level in LEVEL_RULES:
            if re.search(pattern, text, re.IGNORECASE):
                return level
    return supplied


def pakistan_location(location: str) -> bool:
    """Explicit country in a structured location, never a mention in the description."""
    if re.search(
        r"\b(?:except|excluding|exclude|not(?:\s+in)?|outside)\s+(?:Pakistan|PK)\b"
        r"|\b(?:Pakistan|PK)\s+(?:excluded|ineligible|not\s+eligible)\b",
        location,
        re.IGNORECASE,
    ):
        return False
    if re.search(r"\bPakistan\b", location, re.IGNORECASE):
        return True
    return any(
        part.strip().casefold() == "pk" for part in re.split(r"[,/;|()–—]", location)
    )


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


def similar(a, b):
    return bool(
        a["description"]
        and len(a["description"]) >= 100
        and a["location"]
        and all(
            a[k] == b[k]
            for k in (
                "fingerprint",
                "location",
                "work_mode",
                "experience_level",
                "posted_at",
            )
        )
        and ratio(a["normalized_title"], b["normalized_title"]) >= 97
    )
