"""Recognise the same vacancy when two sources list it."""

from rapidfuzz.fuzz import ratio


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
