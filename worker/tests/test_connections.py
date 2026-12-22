from unittest.mock import Mock

import psycopg
import pytest

from jobradar.database import QuotaExceeded, connection, database_error


@pytest.mark.parametrize("recover", [True, False])
def test_transient_retry_is_bounded(monkeypatch, recover):
    monkeypatch.setenv("DATABASE_URL", "postgresql://example.org/db")
    monkeypatch.setenv("EGRESS_MB", "1000")
    monkeypatch.setattr("time.sleep", lambda _: None)
    db = Mock()
    error = psycopg.OperationalError("timeout expired")
    attempt = Mock(side_effect=[error, error, db if recover else error])
    monkeypatch.setattr(psycopg, "connect", attempt)
    if recover:
        assert connection("radar_ingest") is db
        assert db.execute.call_count == 2
    else:
        with pytest.raises(psycopg.OperationalError):
            connection("radar_ingest")
    assert attempt.call_count == 3
    assert all(
        call.kwargs["sslmode"] == "verify-full" for call in attempt.call_args_list
    )
    assert database_error(error) == "NETWORK_ERROR"


def test_no_retry_for_invalid_certificate(monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgresql://example.org/db")
    monkeypatch.setenv("EGRESS_MB", "1000")
    attempt = Mock(side_effect=psycopg.OperationalError("certificate verify failed"))
    monkeypatch.setattr(psycopg, "connect", attempt)
    with pytest.raises(psycopg.OperationalError):
        connection("radar_ingest")
    assert attempt.call_count == 1
    assert database_error(QuotaExceeded()) == "QUOTA_EXCEEDED"
    assert database_error(psycopg.errors.InvalidPassword()) == "AUTHENTICATION_ERROR"
    assert database_error(RuntimeError("private data")) == "DATABASE_ERROR"
