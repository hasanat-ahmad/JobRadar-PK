"""Run the private installation from its own directory without shell profiles."""

import fcntl
import json
import os
import re
import stat
import subprocess
from datetime import UTC, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRIVATE = ROOT / "private"
STATE = PRIVATE / "schedule.json"


def credential(name: str) -> Path:
    path = PRIVATE / name
    if path.is_symlink() or path.stat().st_mode & 0o077:
        raise PermissionError("Use owner-only permissions on worker secrets")
    return path


def sender_token(project: str) -> bytes:
    if not re.fullmatch("[a-z][a-z0-9-]{4,28}[a-z0-9]", project):
        raise ValueError("Invalid Firebase project")
    result = subprocess.run(
        [
            str(ROOT / "google-cloud-sdk/bin/gcloud"),
            "--quiet",
            "--project=" + project,
            "auth",
            "print-access-token",
            "--lifetime=600s",
            "--impersonate-service-account=jobradar-sender@"
            + project
            + ".iam.gserviceaccount.com",
        ],
        env={
            "PATH": "/usr/bin:/bin",
            "HOME": str(Path.home()),
            "CLOUDSDK_CORE_DISABLE_USAGE_REPORTING": "true",
            "CLOUDSDK_CONFIG": str(ROOT / "google-config"),
            "CLOUDSDK_PYTHON": str(ROOT / "worker/.venv/bin/python"),
        },
        capture_output=True,
        check=True,
        timeout=40,
    )
    token = result.stdout.strip()
    if not 20 <= len(token) <= 8192 or len(token.split()) != 1:
        raise ValueError("Invalid sender authorization")
    return token


def run(mode: str, usage: int) -> None:
    account = "notify" if mode == "push" else "collect"
    env = {
        "PATH": "/usr/bin:/bin",
        "PGSSLROOTCERT": str(PRIVATE / "prod-ca-2021.crt"),
        "DATABASE_URL": credential(f"jobradar_{account}.private.url")
        .read_text()
        .strip(),
        "EGRESS_MB": str(usage),
    }
    token = None
    if mode == "push":
        env["FCM_PROJECT"] = (PRIVATE / "firebase-project").read_text().strip()
        if (PRIVATE / "keyless").is_file():
            token = sender_token(env["FCM_PROJECT"])
            env["FCM_TOKEN_STDIN"] = "1"
        else:
            env["GOOGLE_APPLICATION_CREDENTIALS"] = str(
                credential("sender.private.json")
            )
    subprocess.run(
        [str(ROOT / "scripts" / "run.sh"), mode],
        cwd=ROOT,
        env=env,
        input=token,
        # A sync may fetch three batches of up to 125 seconds each.
        timeout=480 if mode == "sync" else 210,
        check=True,
    )


def persist(state: dict) -> None:
    tmp = STATE.with_suffix(".tmp")
    tmp.write_text(json.dumps(state))
    tmp.replace(STATE)


def main() -> None:
    os.umask(0o077)
    flags = os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW | os.O_CLOEXEC
    fd = os.open(PRIVATE / "schedule.lock", flags, 0o600)
    try:
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or info.st_mode & 0o077:
            raise PermissionError("Use an owner-only scheduler lock")
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            print("JobRadar scheduler: already running")
            return
        run_slot()
    finally:
        os.close(fd)


def run_slot() -> None:
    now = datetime.now(UTC)
    month = now.strftime("%Y-%m")
    today = now.date().isoformat()
    state = json.loads(STATE.read_text()) if STATE.exists() else {}
    if state.get("month") != month:
        state = {"month": month, "slots": 0}
    # Conservative reserve per invocation, separate from the dashboard reading.
    state.pop("finished", None)
    state.pop("error", None)
    state.update(started=now.isoformat(), status="STARTED", stage="budget")
    try:
        baseline = int((PRIVATE / "egress-reserve-mb").read_text())
        usage = baseline + (state["slots"] + 1) * 4
        if baseline < 0 or usage >= 3000:
            state.update(status="BLOCKED", error="QUOTA_EXCEEDED")
            raise SystemExit("QUOTA_EXCEEDED")
        state["slots"] += 1
        stages = ["sync"]
        if state.get("discovery") != today:
            stages.append("discover")
        if (PRIVATE / "keyless").is_file() or (
            PRIVATE / "sender.private.json"
        ).is_file():
            stages.append("push")
        for stage in stages:
            state["stage"] = stage
            persist(state)
            run(stage, usage)
            if stage == "discover":
                state["discovery"] = today
        state.update(status="COMPLETED", stage="done")
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        # Do not include subprocess arguments, provider output or credentials.
        state.update(status="FAILED", error=type(exc).__name__)
        raise SystemExit(
            f"JobRadar {state['stage']} failed: {state['error']}"
        ) from None
    finally:
        state["finished"] = datetime.now(UTC).isoformat()
        persist(state)


if __name__ == "__main__":
    main()
