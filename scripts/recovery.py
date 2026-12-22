"""Issue a short-lived code from a trusted operator terminal. Never run in CI."""

import json
import re
import subprocess
import sys
from pathlib import Path

import httpx


def request_code(client: httpx.Client, endpoint: str, key: str, email: str) -> str:
    if not re.fullmatch(r"https://[a-z0-9]{20}\.supabase\.co", endpoint):
        raise ValueError
    response = client.post(
        endpoint + "/auth/v1/admin/generate_link",
        headers={"apikey": key},
        json={"type": "recovery", "email": email},
    )
    response.raise_for_status()
    data = response.json()
    code = data["email_otp"]
    if (
        not re.fullmatch(r"[0-9]{6,10}", code)
        or data["email"].casefold() != email.casefold()
    ):
        raise ValueError
    return code


def main() -> None:
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        raise SystemExit("An interactive operator terminal is required.")
    admin = Path(__file__).resolve().parents[1] / ".local" / "admin"
    endpoint = json.loads((admin / "client.private.json").read_text())["SUPABASE_URL"]
    if not re.fullmatch(r"https://[a-z0-9]{20}\.supabase\.co", endpoint):
        raise ValueError
    ref = endpoint.split("//")[1].split(".")[0]
    email = input("Verified account email: ").strip()
    if not re.fullmatch(r"[^@\s]+@[^@\s]+", email):
        raise ValueError
    if input(f"Type the project reference to issue a recovery code ({ref}): ") != ref:
        raise SystemExit("Cancelled.")
    result = subprocess.run(
        [
            str(admin / "node_modules/.bin/supabase"),
            "projects",
            "api-keys",
            "--reveal",
            "--remote=" + ref,
            "-o",
            "json",
        ],
        capture_output=True,
        check=True,
        timeout=60,
    )
    (key,) = [
        entry["api_key"]
        for entry in json.loads(result.stdout)
        if entry["type"] == "secret" and entry["name"] == "default"
    ]
    with httpx.Client(trust_env=False, timeout=20, follow_redirects=False) as client:
        code = request_code(client, endpoint, key, email)
    print("One-time recovery code", code)


if __name__ == "__main__":
    try:
        main()
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        IndexError,
        AttributeError,
        httpx.HTTPError,
        subprocess.SubprocessError,
    ):
        raise SystemExit(
            "Recovery could not be initiated. Check project access."
        ) from None
