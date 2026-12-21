#!/bin/bash
set -euo pipefail
export PATH="$PWD/.local:$PATH"
python3 - <<'PY'
from pathlib import Path
from tempfile import TemporaryDirectory
import shutil,subprocess
with TemporaryDirectory() as tmp:
    for item in subprocess.check_output(['git','ls-files','-co','--exclude-standard','-z']).split(b'\0'):
        if not item: continue
        p=Path(item.decode())
        if p.is_file() and not p.is_symlink():
            out=Path(tmp)/p
            out.parent.mkdir(exist_ok=True,parents=True)
            shutil.copyfile(p,out)
    subprocess.run(['gitleaks','dir','--redact',tmp],check=True)
PY
