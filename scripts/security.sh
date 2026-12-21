#!/bin/bash
set -eu
export PATH="$PWD/.local:$PATH"
actionlint
scripts/scan-working-tree.sh
if git rev-parse --verify HEAD >/dev/null 2>&1; then gitleaks git --redact; fi
osv-scanner scan source -L mobile/pubspec.lock -L worker/uv.lock
worker/.venv/bin/pip-audit --local
