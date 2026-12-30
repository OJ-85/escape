"""Checks what translations need: no words outside the text files, frozen English texts, and
translations that work in the game. See docs/features/loc.md."""

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/loc"))

import freeze  # noqa: E402
import loc_scan  # noqa: E402
from loc_texts import SOURCE, TEXT, english, faults, languages, mark, translation  # noqa: E402

TOLD = 8


def frozen_problems() -> list[str]:
    found = freeze.changes()
    if not found:
        return []
    files = sorted({file for file, *_ in found})
    result = [f"{file}.csv: the text {key} is {what}" for file, key, what, _ in found[:TOLD]]
    if len(found) > TOLD:
        result.append(f"... and {len(found) - TOLD} more")
    result.append(
        "The texts are frozen, because each change costs a translation. If you need this one, run "
        f"python3 tools/loc/freeze.py --accept {' '.join(files)}"
    )
    return result


def language_problems(locale: str) -> list[str]:
    result = []
    source = english()
    facts = json.loads((TEXT / locale / "language.json").read_text(encoding="utf-8"))
    if not facts.get("name"):
        result.append(f"{locale}/language.json has no name")
    count = old = 0
    for file, rows in translation(locale).items():
        for key, row in rows.items():
            now = source.get(file, {}).get(key)
            if now is None:
                result.append(f"{locale}/{file}.csv: {key} is not in the English texts")
                continue
            count += 1
            old += row[SOURCE] != mark(now)
            result += [f"{locale}/{file}.csv: {key} {fault}" for fault in faults(now, row[locale])]
    total = sum(map(len, source.values()))
    print(f"{locale}: {count} of {total} texts, {old} of them from an older English text")
    return result


def run_tests() -> int:
    """No other stage runs the tests of these tools."""
    folder = str(ROOT / "tools/loc")
    command = [sys.executable, "-B", "-m", "unittest", "discover", "-q", "-s", folder]
    return subprocess.run(command, check=False).returncode


def main() -> int:
    problems = [f"{where} belongs in content/text" for where in loc_scan.all_found()]
    problems += frozen_problems()
    for locale in languages():
        problems += language_problems(locale)
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Localisation: {len(languages())} translations, {len(problems)} problems")
    return 1 if problems else run_tests()


if __name__ == "__main__":
    sys.exit(main())
