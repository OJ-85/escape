"""Check recipes against the installed pictures using the painter's pinned environment."""

import subprocess
from pathlib import Path

if __name__ == "__main__":
    run = Path(__file__).resolve().parents[1] / "artpaint" / "run.sh"
    raise SystemExit(subprocess.call([run, "check"]))
