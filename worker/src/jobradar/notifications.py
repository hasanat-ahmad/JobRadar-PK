import os
import re
import sys

import httpx
from google.auth.transport.requests import Request
from google.oauth2 import service_account

from .database import connection


def send(client, url, access, row):
    response = client.post(
        url,
        headers={"Authorization": "Bearer " + access},
        json={
            "message": {
                "token": row["token"],
                "notification": {"title": "JobRadar PK", "body": "New job match"},
                "data": {"job_id": str(row["job_id"])},
                "android": {"notification": {"tag": str(row["job_id"])}},
            }
        },
    )
    if response.status_code == 200:
        return "SENT"
    if response.status_code == 404:
        try:
            details = response.json().get("error", {}).get("details", [])
        except (ValueError, AttributeError):
            details = []
        if isinstance(details, list) and any(
            isinstance(detail, dict) and detail.get("errorCode") == "UNREGISTERED"
            for detail in details
        ):
            return "INVALID"
    return (
        "PENDING"
        if response.status_code in (408, 429, 500, 502, 503, 504)
        else "FAILED"
    )


def deliver(db, client, url, access):
    if not db.execute("select pg_try_advisory_lock(51034) ok").fetchone()["ok"]:
        return
    db.execute(
        "delete from notification_events where created_at<now()-interval '30 days'"
    )
    db.execute("delete from device_tokens where last_seen_at<now()-interval '60 days'")
    rows = db.execute("""select e.id,e.user_id,e.job_id,d.token,e.attempt_count from notification_events e
 join jobs j on j.id=e.job_id join radar.members m on m.user_id=e.user_id
 join user_preferences p on p.user_id=e.user_id
 join lateral (select token from device_tokens where user_id=e.user_id and platform in ('android','ios') order by last_seen_at desc limit 1) d on true
 where p.notification_enabled and j.status='ACTIVE' and (j.expires_at is null or j.expires_at>now())
 and (p.preferred_categories='{}' or j.category=any(p.preferred_categories)
  or (j.category='BOTH' and p.preferred_categories && array['AI_ML','MOBILE_DEVELOPMENT']))
 and (p.preferred_locations='{}' or exists(select from unnest(p.preferred_locations) city where strpos(lower(j.location),lower(city))>0))
 and (p.preferred_work_modes='{}' or j.work_mode=any(p.preferred_work_modes))
 and (p.preferred_experience_levels='{}' or j.experience_level=any(p.preferred_experience_levels))
 and (p.preferred_employment_types='{}' or j.employment_type=any(p.preferred_employment_types))
 and e.delivery_status='PENDING' and e.due_at<=now() and attempt_count<3
 and e.created_at>now()-interval '2 days' order by e.created_at limit 20""").fetchall()
    for row in rows:
        db.execute(
            "update notification_events set attempt_count=attempt_count+1,due_at=now()+interval '2 hours' where id=%s",
            (row["id"],),
        )
        try:
            status = send(client, url, access, row)
        except (httpx.HTTPError, ValueError):
            status = "PENDING"
        if status == "INVALID":
            db.execute(
                "delete from device_tokens where user_id=%s and token=%s",
                (row["user_id"], row["token"]),
            )
            # Give another recently registered device a bounded opportunity.
            status = "PENDING"
        if row["attempt_count"] >= 2 and status == "PENDING":
            status = "FAILED"
        db.execute(
            "update notification_events set delivery_status=%s,sent_at=case when %s='SENT' then now() end where id=%s",
            (status, status, row["id"]),
        )
        if status == "PENDING":
            break
    print({"eligible": len(rows)})


def main():
    project = os.environ["FCM_PROJECT"]
    if not re.fullmatch("[a-z][a-z0-9-]{4,28}[a-z0-9]", project):
        raise ValueError
    if os.environ.get("FCM_TOKEN_STDIN") == "1":
        token = sys.stdin.read(8193).strip()
        if not 20 <= len(token) <= 8192 or len(token.split()) != 1:
            raise ValueError("Invalid sender authorization")
    else:
        credentials = service_account.Credentials.from_service_account_file(
            os.environ["GOOGLE_APPLICATION_CREDENTIALS"],
            scopes=["https://www.googleapis.com/auth/firebase.messaging"],
        )
        credentials.refresh(Request())
        token = credentials.token
    with (
        connection("radar_push") as db,
        httpx.Client(timeout=8, trust_env=False) as client,
    ):
        deliver(
            db,
            client,
            f"https://fcm.googleapis.com/v1/projects/{project}/messages:send",
            token,
        )


if __name__ == "__main__":
    try:
        main()
    except Exception:
        sys.exit("NOTIFICATION_ERROR")
