#!/bin/sh
cd worker
exec env -i PATH=/usr/bin:/bin PYTHONPATH=src .venv/bin/python -m jobradar.cli fetch "$@"
