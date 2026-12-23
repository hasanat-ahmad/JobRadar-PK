"""Decide what a job is about, how senior it is and whether it is open to Pakistan."""

import re

from .config import config

KEYWORDS = config("keywords")


def matches(group, text):
    return [
        w
        for w in KEYWORDS[group]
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
