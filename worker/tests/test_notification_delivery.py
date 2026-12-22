from unittest.mock import Mock

import httpx
import pytest

from jobradar.notifications import deliver, send


@pytest.mark.parametrize(
    "body", [None, [], {"error": []}, {"error": {"details": None}}]
)
def test_unrecognized_404_does_not_revoke_token(body):
    with httpx.Client(
        transport=httpx.MockTransport(lambda _: httpx.Response(404, json=body))
    ) as client:
        assert (
            send(client, "https://example.org", "test", {"token": "test", "job_id": 1})
            == "FAILED"
        )


@pytest.mark.parametrize(
    "attempt,expected", [(0, "PENDING"), (1, "PENDING"), (2, "FAILED")]
)
def test_unregistered_device_removed_and_retry_bounded(attempt, expected):
    db = Mock()
    row = {"id": 1, "user_id": 2, "job_id": 3, "token": "old", "attempt_count": attempt}
    db.execute.return_value.fetchone.return_value = {"ok": True}
    db.execute.return_value.fetchall.return_value = [row]
    with httpx.Client(
        transport=httpx.MockTransport(
            lambda _: httpx.Response(
                404, json={"error": {"details": [{"errorCode": "UNREGISTERED"}]}}
            )
        )
    ) as client:
        deliver(db, client, "https://example.org", "mock")
    calls = db.execute.call_args_list
    assert any(
        "delete from device_tokens where user_id" in call.args[0]
        and call.args[1] == (2, "old")
        for call in calls
    )
    assert calls[-1].args[1] == (expected, expected, 1)


def test_transient_request_timeout_is_retryable():
    with httpx.Client(
        transport=httpx.MockTransport(lambda _: httpx.Response(408))
    ) as client:
        assert (
            send(client, "https://example.org", "test", {"token": "test", "job_id": 1})
            == "PENDING"
        )
