# JobRadar PK

A private, single-operator job reader for mobile engineering and AI/ML roles. A scheduled Python worker feeds Supabase PostgreSQL. Flutter signs in with Supabase Auth and reads through RLS. Push is optional. No hosted application server, paid search, subscriptions or store distribution.

**Local build, external setup pending.** The release APK opens a connection screen. It needs your own Free project with migrations and an authorized account. Never enter a database password or service key there. No external deployment has been performed.

## Start here

1. Read the [access review](docs/SOURCE_COMPLIANCE.md), [limits](docs/FREE_TIER_AUDIT.md) and [release gates](docs/SECURITY.md).
2. On Apple Silicon install PostgreSQL 16 client and server tools, uv, Python 3.11.5 or newer, Flutter stable 3.50.3 with Android SDK and Xcode for Mac. Make sure initdb, pg_ctl and psql are on PATH. Run as your own user.
3. From the root run the offline checks after installing locked packages.

```sh
uv sync --locked --directory worker
scripts/check.sh
(cd mobile && flutter pub get --enforce-lockfile && flutter analyze && flutter test)
```

4. Follow [deployment](docs/DEPLOYMENT.md) to connect the database, run the worker and install the Android build. Release paths are mobile/build/app/outputs/flutter-apk/app-release.apk and mobile/build/macos/Build/Products/Release/jobradar.app. Both are local ignored outputs.
5. Use Discover to search or filter. Open a job to see its source, match reasons, dates and private application notes. An Apply action opens the source in a browser. No applications are submitted by JobRadar.

The live check found Pakistan-eligible jobs on Himalayas. It does not establish that every employer is Pakistani. Remote OK and Arbeitnow returned no matches during this sample. Company access requires independent permission. [Limitations](docs/KNOWN_LIMITATIONS.md) and [progress](docs/IMPLEMENTATION_PLAN.md) distinguish tested behavior from manual gates.

## Engineering references

[Architecture](docs/ARCHITECTURE.md) · [Schema](docs/DATABASE_SCHEMA.md) · [Collection](docs/DATA_COLLECTION.md) · [Registry](docs/SOURCE_REGISTRY.md) · [Threats](docs/THREAT_MODEL.md) · [Testing](docs/TESTING.md) · [Maintenance](docs/MAINTENANCE.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)
