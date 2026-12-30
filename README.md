# JobRadar PK

An Android and iOS app with a job feed for mobile engineering and AI/ML roles open to applicants in Pakistan. A scheduled Python worker feeds Supabase PostgreSQL. Flutter signs in with Supabase Auth and reads through RLS. Push is optional. No hosted application server, paid search, subscriptions or store distribution.

The configured Android release opens directly to sign-in. Its public client configuration is supplied at build time. A fresh build without these values opens a connection screen. Use a dedicated Free project with the migrations applied and a confirmed account. Never enter a database password or service key in the app. The collector runs on the operator's Mac, independent of the phone, and pauses while the Mac sleeps.

## Screenshots

Version 1.6.0 on a Pixel 7a in the dark theme, with live listings from [Himalayas](https://himalayas.app). A light theme is included.

| Jobs | Job details | Filters |
|---|---|---|
| <img src="docs/screenshots/jobs.png" width="240" alt="Jobs tab listing 66 roles with Mobile and AI/ML tabs"> | <img src="docs/screenshots/details.png" width="240" alt="Job details with level, location, dates, skills and the Apply and Track buttons"> | <img src="docs/screenshots/filters.png" width="240" alt="Filter sheet with sort, level, location, type and skill choices"> |

## Using the app

Four tabs: **Jobs**, **Saved**, **Applied** and **Settings**.

- **Jobs** lists active roles, newest first. Choose Mobile or AI/ML, search by title, company or skill, or open the filters to narrow and sort. Roles matching both fields appear in either. Pull down to refresh. A red line appears when a source is behind.
- Tap a job for its details. **Track** starts an application, and the progress bar follows it: To apply, Applied, Test, Interview, Offer. Move it forward in one tap, or choose **Edit** to add private notes, close it or stop tracking. Stopping deletes the notes.
- **Applied** groups applications by stage.
- Jobs closing within a week show how long is left. Choose **Closing soon** in the filters to sort by closing date.
- The phone reminds you two days before a job you saved or marked To apply closes, or the day before if you save it later than that. It also reminds you to follow up a week after you apply, if the job is still marked Applied. Reminders arrive between 10:00 and 11:00, even offline. Switch either kind off under **Settings → Reminders**.
- The underlined name on each listing opens the provider's page.

## Accounts

Choose **Sign up** and register with an email and password, or use **Continue with Google**. For email, open the confirmation link on the phone, then sign in. There is no approval step: every confirmed account can read the job feed. Saved jobs, applications, notes and preferences stay private to each account.

The hosted project currently uses Supabase's built-in email, which only delivers to members of the project's team. Until an SMTP service is configured, other people need Google to join. See [accounts and sign-in](docs/DEPLOYMENT.md#accounts-and-sign-in).

- **Forgot password?** on the sign-in screen emails a reset link. Enter your email first, then open the link on the same phone.
- **Settings → Change password** asks for the current password and a different one of at least 12 characters.
- **Settings → Delete account and data** removes the account and its private records.

## Personal Android features

- Open a job with detected skills and tap **Compare skills**. Paste text to see matched and missing terms. The app clears the input after comparing locally.
- **Settings → Job insights** summarizes up to 100 recent active listings. Employer and location counts describe this feed only.
- **Settings → Notify on this phone** requests Android permission when you save. Only new matching jobs trigger alerts. The page counts how many current jobs match your choices.

## Start here

1. Read the [access review](docs/SOURCE_COMPLIANCE.md), [limits](docs/FREE_TIER_AUDIT.md) and [release gates](docs/SECURITY.md).
2. On Apple Silicon install PostgreSQL 16 client and server tools, uv, Python 3.11.5 or newer, Flutter stable 3.50.3 with Android SDK and, for iOS development, Xcode. Make sure initdb, pg_ctl and psql are on PATH. Run as your own user.
3. From the root run the offline checks after installing locked packages.

```sh
uv sync --locked --directory worker
scripts/check.sh
(cd mobile && flutter pub get --enforce-lockfile && flutter analyze && flutter test)
```

4. Follow [deployment](docs/DEPLOYMENT.md) to connect the database, run the worker and install the Android build. The signed APK is at `mobile/build/app/outputs/flutter-apk/app-release.apk`. Desktop and web app targets are disabled. A Mac can still host the worker and build tools.
5. The Apply button opens the source in a browser. No applications are submitted by JobRadar.

The live check found Pakistan-eligible jobs on Himalayas. It does not establish that every employer is Pakistani. Remote OK returned no matches during this sample. Arbeitnow is turned off. Company access requires independent permission. [Limitations](docs/KNOWN_LIMITATIONS.md) and [progress](docs/IMPLEMENTATION_PLAN.md) distinguish tested behavior from manual gates.

## Engineering references

[Architecture](docs/ARCHITECTURE.md) · [Schema](docs/DATABASE_SCHEMA.md) · [Collection](docs/DATA_COLLECTION.md) · [Registry](docs/SOURCE_REGISTRY.md) · [Threats](docs/THREAT_MODEL.md) · [Testing](docs/TESTING.md) · [Maintenance](docs/MAINTENANCE.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)
