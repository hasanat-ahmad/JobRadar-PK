import json
from unittest.mock import patch

import pytest
import scheduled


def test_daily_discovery_and_sender_opt_in(tmp_path, monkeypatch):
    monkeypatch.setattr(scheduled, "PRIVATE", tmp_path)
    path = tmp_path / "schedule.json"
    monkeypatch.setattr(scheduled, "STATE", path)
    (tmp_path / "egress-reserve-mb").write_text("1000")
    with patch.object(scheduled, "run") as run, patch.object(scheduled.os, "umask"):
        scheduled.main()
        (tmp_path / "sender.private.json").touch()
        scheduled.main()
        assert [c.args for c in run.call_args_list] == [
            ("sync", 1004),
            ("discover", 1004),
            ("sync", 1008),
            ("push", 1008),
        ]
        assert json.loads(path.read_text())["status"] == "COMPLETED"
        (tmp_path / "egress-reserve-mb").write_text("2999")
        with pytest.raises(SystemExit, match="QUOTA_EXCEEDED"):
            scheduled.main()
        assert run.call_count == 4


def test_unsafe_file_permissions(tmp_path, monkeypatch):
    monkeypatch.setattr(scheduled, "PRIVATE", tmp_path)
    path = tmp_path / "sender.private.json"
    path.touch(mode=0o600)
    assert scheduled.credential(path.name) == path
    path.chmod(0o644)
    with pytest.raises(PermissionError):
        scheduled.credential(path.name)


def test_keyless_token_only_reaches_push_stdin(tmp_path, monkeypatch):
    monkeypatch.setattr(scheduled, "PRIVATE", tmp_path)
    (tmp_path / "keyless").touch()
    (tmp_path / "firebase-project").write_text("test-project")
    for role in ("collect", "notify"):
        p = tmp_path / f"jobradar_{role}.private.url"
        p.write_text("unused")
        p.chmod(0o600)
    with patch.object(scheduled.subprocess, "run") as execute:
        execute.return_value.stdout = b"x" * 30
        scheduled.run("sync", 1000)
        scheduled.run("push", 1000)
        sync, auth, push = execute.call_args_list
        assert sync.kwargs["input"] is None
        assert "DATABASE_URL" not in auth.kwargs["env"]
        assert push.kwargs["input"] == b"x" * 30
        assert "x" * 30 not in str(push.kwargs["env"])
        assert push.kwargs["env"]["FCM_TOKEN_STDIN"] == "1"
        execute.return_value.stdout = b""
        with pytest.raises(ValueError):
            scheduled.sender_token("test-project")


def test_failed_sync_has_a_finished_state_and_no_sensitive_output(
    tmp_path, monkeypatch
):
    monkeypatch.setattr(scheduled, "PRIVATE", tmp_path)
    path = tmp_path / "schedule.json"
    monkeypatch.setattr(scheduled, "STATE", path)
    (tmp_path / "egress-reserve-mb").write_text("1000")
    failure = scheduled.subprocess.CalledProcessError(1, ["sensitive-command"])
    with (
        patch.object(scheduled, "run", side_effect=failure),
        patch.object(scheduled.os, "umask"),
        pytest.raises(SystemExit, match="sync failed"),
    ):
        scheduled.main()
    state = json.loads(path.read_text())
    assert state["stage"] == "sync" and state["status"] == "FAILED"
    assert state["finished"] >= state["started"]
    assert "sensitive" not in path.read_text()
