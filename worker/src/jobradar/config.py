from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[3]


def config(name: str):
    return yaml.safe_load((ROOT / "config" / f"{name}.yaml").read_text())


LIMIT = config("limits")
