"""Approve only a verified Supabase account from the owner's terminal."""

import json
import re
import subprocess
import sys
import uuid
from pathlib import Path


def grant_sql(account: str) -> str:
    uid = uuid.UUID(account)
    return f"""insert into radar.members(user_id)
    select id from auth.users where id='{uid}' and email_confirmed_at is not null
    and deleted_at is null and not is_anonymous
    on conflict do nothing returning user_id"""


def main() -> None:
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        raise SystemExit("Use a trusted interactive terminal.")
    admin = Path(__file__).resolve().parents[1] / ".local" / "admin"
    url = json.loads((admin / "client.private.json").read_text())["SUPABASE_URL"]
    match = re.fullmatch(r"https://([a-z0-9]{20})\.supabase\.co", url)
    if not match:
        raise SystemExit("Check project configuration.")

    def query(statement: str):
        response = subprocess.run(
            [
                str(admin / "node_modules/.bin/supabase"),
                "db",
                "query",
                "--yes",
                statement,
                "--remote=" + match[1],
                "-o",
                "json",
            ],
            check=True,
            capture_output=True,
            text=True,
            timeout=60,
        )
        return json.loads(response.stdout)["rows"]

    uid = uuid.UUID(input("Account ID from the pending screen: ").strip())
    rows = query(
        f"select email from auth.users where id='{uid}' and email_confirmed_at is not null and deleted_at is null and not is_anonymous"
    )
    if len(rows) != 1 or not rows[0]["email"]:
        raise SystemExit("No verified account found.")
    email = rows[0]["email"]
    print("Verified account", ascii(email))
    if input("Re-enter this email to grant private feed access: ").strip() != email:
        raise SystemExit("Cancelled.")
    print(
        "Approved."
        if query(grant_sql(str(uid)))
        else "Already approved or no longer eligible."
    )


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError):
        raise SystemExit(
            "Approval failed. Check the UUID and project access."
        ) from None
