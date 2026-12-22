import json

import httpx
import pytest
from recovery import request_code


def test_owner_recovery():
    def respond(req):
        assert req.url.path == "/auth/v1/admin/generate_link"
        assert json.loads(req.content) == {
            "type": "recovery",
            "email": "owner@example.org",
        }
        return httpx.Response(
            200, json={"email": "owner@example.org", "email_otp": "000123"}
        )

    with httpx.Client(transport=httpx.MockTransport(respond)) as client:
        url = "https://abcdefghijklmnopqrst.supabase.co"
        assert request_code(client, url, "mock", "owner@example.org") == "000123"
        with pytest.raises(ValueError):
            request_code(client, url + ".invalid", "mock", "owner@example.org")


def test_unexpected_user():
    with (
        httpx.Client(
            transport=httpx.MockTransport(
                lambda _: httpx.Response(
                    200, json={"email": "other@example.org", "email_otp": "000123"}
                )
            )
        ) as client,
        pytest.raises(ValueError),
    ):
        request_code(
            client,
            "https://abcdefghijklmnopqrst.supabase.co",
            "mock",
            "owner@example.org",
        )


def test_approval_requires_uuid_and_verified_account():
    from approve import grant_sql

    with pytest.raises(ValueError):
        grant_sql("x' or true --")
    sql = grant_sql("00000000-0000-4000-8000-000000000001")
    assert "email_confirmed_at is not null" in sql and "not is_anonymous" in sql
