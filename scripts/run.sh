#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../worker"
export PYTHONPATH=src
case "$1" in
discover) env -i PATH=/usr/bin:/bin PYTHONPATH=src .venv/bin/python -m jobradar.cli sitemaps | .venv/bin/python -m jobradar.cli discover ;;
push) exec .venv/bin/python -m jobradar.notifications ;;
sync|expire) exec .venv/bin/python -m jobradar.cli "$1" ;;
*) exit 2 ;;
esac
