#!/bin/bash
set -eu
unset PGSERVICE PGSERVICEFILE PGHOSTADDR PGPASSWORD PGOPTIONS PGPORT PGUSER PGDATABASE PGHOST
dir=$(mktemp -d /tmp/jobradar.XXXXXXXX)
export PGHOST="$dir" PGDATABASE=postgres
initdb -D "$dir/db" -A trust -E UTF8 >/dev/null
pg_ctl -D "$dir/db" -o "-k $dir -h ''" -l "$dir/log" start
trap 'pg_ctl -D "$dir/db" stop; python3 -c "import sys,shutil; shutil.rmtree(sys.argv[1])" "$dir"' EXIT
psql -Xq -v ON_ERROR_STOP=1 -f supabase/tests/auth.sql
for f in supabase/migrations/*.sql supabase/tests/access.sql; do psql -Xq -v ON_ERROR_STOP=1 -f "$f"; done
if test -f worker/tests/test_db.py; then
 cd worker
 if [[ ${JR_COVERAGE:-} == 1 ]]; then
  JR_TEST_DB=1 .venv/bin/pytest -q tests/test_db.py --cov=jobradar --cov-append --cov-report=term-missing --cov-fail-under=80
 else
  JR_TEST_DB=1 .venv/bin/pytest -qs tests/test_db.py
 fi
fi
