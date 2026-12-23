"""Source adapters. Register a new kind in ADAPTERS, then use it in config/sources.yaml."""

from .base import BaseJobSource
from .boards import Arbeitnow, Board, RemoteOK
from .employers import ATS, Company
from .feeds import Feed, Manual

ADAPTERS: dict[str, type[BaseJobSource]] = {
    "board": Board,
    "remoteok": RemoteOK,
    "arbeitnow": Arbeitnow,
    "ats": ATS,
    "company": Company,
    "feed": Feed,
    "manual": Manual,
}

__all__ = [
    "ADAPTERS",
    "ATS",
    "Arbeitnow",
    "BaseJobSource",
    "Board",
    "Company",
    "Feed",
    "Manual",
    "RemoteOK",
]
