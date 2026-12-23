import asyncio
import json
import socket
import sys

import httpx

from .config import LIMIT, config
from .pipeline import process
from .security import Network, Rejected
from .sources import ADAPTERS


def code(exc):
    """Map a failure to a code that is safe to store and show."""
    if isinstance(exc, Rejected):
        return "SECURITY_REJECTION"
    if isinstance(exc, (TimeoutError, httpx.TimeoutException)):
        return "TIMEOUT"
    if isinstance(exc, httpx.HTTPStatusError):
        return {
            429: "RATE_LIMITED",
            401: "AUTHENTICATION_ERROR",
            403: "ACCESS_DENIED",
        }.get(exc.response.status_code, "SOURCE_UNAVAILABLE")
    if isinstance(exc, (httpx.HTTPError, socket.gaierror)):
        return "NETWORK_ERROR"
    if str(exc) == "QUOTA_EXCEEDED":
        return "QUOTA_EXCEEDED"
    return "PARSING_ERROR"


async def collect():
    net = Network()
    plan = json.load(sys.stdin) if "scheduled" in sys.argv else None
    selected = [
        cfg
        for cfg in config("sources")
        if cfg.get("approved") and (plan is None or cfg["name"] in plan)
    ]
    for cfg in selected[: LIMIT["requests"] // LIMIT["per_source"]]:
        data = {"name": cfg["name"], "jobs": []}
        adapter = None
        try:
            adapter = ADAPTERS[cfg["kind"]](cfg, net)
            rows = await asyncio.wait_for(
                adapter.fetch_jobs((plan or {}).get(cfg["name"])), 30
            )
            data["unchanged"] = rows is None
            before = adapter.invalid
            for raw in rows or []:
                try:
                    job = process(raw, adapter.allowed, cfg.get("verified_pk", False))
                    if job:
                        data["jobs"].append(raw)
                except (ValueError, TypeError, KeyError, AttributeError):
                    adapter.reject(raw, "validate")
            if rows and adapter.invalid - before == len(rows):
                data["error"] = "VALIDATION_ERROR"
            data.update(
                invalid=adapter.invalid,
                total=len(rows or []),
                validators=adapter.validators,
            )
        except Exception as e:
            data.update(error=code(e))
        if adapter and adapter.invalid:
            data.update(invalid=adapter.invalid, quarantine=adapter.quarantine)
        print(json.dumps(data), flush=True)


def run(command):
    """Run a command that needs the database."""
    from .database import connection, database_error
    from .discovery import expand, pending
    from .storage import expire
    from .sync import sync

    commands = {"sync": sync, "expire": expire, "discover": expand}
    try:
        with connection("radar_ingest") as db:
            commands[command](db)
            if command == "discover":
                pending(db, sys.stdin.read(220000).splitlines())
    except Exception as error:
        sys.exit(database_error(error))


def main():
    command = sys.argv[1]
    # These two run with a cleared environment and must not load the database.
    if command == "sitemaps":
        from .discovery import discover

        asyncio.run(discover())
    elif command == "fetch":
        asyncio.run(collect())
    else:
        run(command)


if __name__ == "__main__":
    main()
