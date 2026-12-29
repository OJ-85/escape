"""Checks that the quests, conversations and texts of the jobs match their templates."""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/jobs"))

from expand import results  # noqa: E402


def main() -> int:
    problems = 0
    files = results()
    for path, text in files.items():
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            print(f"ERROR: {path.relative_to(ROOT)} is out of date. Run tools/jobs/expand.py")
            problems += 1
    print(f"Jobs: {len(files)} files compared, {problems} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
