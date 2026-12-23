"""Connect to PostgreSQL with bounded retries and safe error codes."""

import os

import psycopg
from psycopg import sql
from psycopg.rows import dict_row
from tenacity import (
    Retrying,
    retry_if_exception,
    stop_after_attempt,
    wait_random_exponential,
)


class QuotaExceeded(ValueError):
    def __init__(self):
        super().__init__("QUOTA_EXCEEDED")


def transient_connection_error(error: BaseException) -> bool:
    if not isinstance(error, psycopg.OperationalError):
        return False
    if error.sqlstate:
        return error.sqlstate in {"08001", "08006", "57P03"}
    # libpq often supplies no SQLSTATE until the connection is established.
    return any(
        phrase in str(error).lower()
        for phrase in (
            "timeout expired",
            "connection timed out",
            "network is unreachable",
            "could not translate host name",
            "temporary failure in name resolution",
            "connection refused",
            "connection reset by peer",
            "no route to host",
        )
    )


def database_error(error: Exception) -> str:
    if isinstance(error, QuotaExceeded):
        return "QUOTA_EXCEEDED"
    if isinstance(error, psycopg.Error) and (error.sqlstate or "").startswith("28"):
        return "AUTHENTICATION_ERROR"
    if transient_connection_error(error):
        return "NETWORK_ERROR"
    return "DATABASE_ERROR"


def connection(role):
    url = psycopg.conninfo.conninfo_to_dict(os.environ["DATABASE_URL"])
    if float(os.environ["EGRESS_MB"]) >= 3000 or not 0 <= float(
        os.environ["EGRESS_MB"]
    ):
        raise QuotaExceeded()
    if not url.get("host"):
        raise ValueError("Missing database host")
    # Retry connection establishment only. Never replay writes or notifications.
    connect = Retrying(
        stop=stop_after_attempt(3),
        wait=wait_random_exponential(multiplier=5, min=3, max=12),
        retry=retry_if_exception(transient_connection_error),
        reraise=True,
    )
    db = connect(
        psycopg.connect,
        os.environ["DATABASE_URL"],
        sslmode="verify-full",
        connect_timeout=8,
        row_factory=dict_row,
        autocommit=True,
    )
    db.execute(sql.SQL("set role {}").format(sql.Identifier(role)))
    db.execute("set statement_timeout='10s'")
    return db
