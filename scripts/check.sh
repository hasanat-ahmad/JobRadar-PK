#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../worker"
export PATH="$PWD/.venv/bin:$PATH"
ruff format --check src tests
ruff check src tests
mypy src
bandit -r src -ll
pytest -q --ignore=tests/test_db.py --cov=jobradar --cov-report=
cd ..
pytest -q scripts/test_scheduled.py scripts/test_recovery.py
JR_COVERAGE=1 scripts/db-test.sh
