"""Checks how loud every sound is in the game: its own loudness plus the volume it is played at.

    python3 tools/validate/check_loudness.py          the check
    python3 tools/validate/check_loudness.py --fix    moves each volume just inside its limits

Limits: tools/sfxgen/mix.json, by asset ID; the first pattern that fits counts. The loudness was
measured by tools/sfxgen/run.sh, because the checks have neither NumPy nor a decoder.
"""

import json
import sys
import zlib
from fnmatch import fnmatchcase
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOUNDS = ROOT / "content/sounds"
TABLES = ROOT / "tools/sfxgen/loudness"
# Volumes are written with one decimal.
SLACK = 0.1
MEASURE = "run tools/sfxgen/run.sh --measure"


def read(path: Path) -> dict | list:
    return json.loads(path.read_text(encoding="utf-8"))


def write_sounds(path: Path, entries: list[dict]) -> None:
    lines = ",\n".join("  " + json.dumps(entry, ensure_ascii=False) for entry in entries)
    path.write_text(f"[\n{lines}\n]\n", encoding="utf-8")


def measured() -> tuple[dict[str, float], list[str]]:
    """The loudness of every sound file, and what is wrong with the tables."""
    rows: dict[str, list] = {}
    for table in sorted(TABLES.glob("*.json")):
        rows |= read(table)
    problems = []
    for manifest in sorted((ROOT / "assets/manifest").glob("*.json")):
        for entry in read(manifest):
            path = ROOT / entry["path"]
            if entry["type"] not in ("sfx", "music") or not path.is_file():
                continue
            if entry["id"] not in rows:
                problems.append(f"{entry['id']} was never measured: {MEASURE}")
            elif zlib.crc32(path.read_bytes()) != rows[entry["id"]][1]:
                problems.append(f"{entry['id']} has changed since it was measured: {MEASURE}")
    return {key: row[0] for key, row in rows.items()}, problems


def limits(rules: list, sound: str) -> tuple[float, float]:
    return next((low, high) for pattern, low, high in rules if fnmatchcase(sound, pattern))


def main() -> int:
    fix = "--fix" in sys.argv
    loudness, problems = measured()
    rules = read(ROOT / "tools/sfxgen/mix.json")
    played: set[str] = set()
    count = 0

    def judge(sound: str, files: list[str], volume: float) -> float:
        """How much louder it should be, and a problem when that is not 0."""
        nonlocal count
        known = [loudness[file] for file in files if file in loudness]
        if not known:
            return 0.0
        count += 1
        heard = sum(known) / len(known) + volume
        low, high = limits(rules, sound)
        change = max(low - heard, 0) + min(high - heard, 0)
        if abs(change) > SLACK:
            problems.append(
                f"{sound} is at {heard:.1f} LUFS, not between {low} and {high}:"
                f" change volume_db by {change:.1f}"
            )
        return change

    for path in sorted(SOUNDS.glob("*.json")):
        entries = read(path)
        changed = False
        for entry in entries:
            files = entry.get("variants") or [entry["id"]]
            played.update(files)
            volume = entry.get("volume_db", 0)
            change = judge(entry["id"], files, volume)
            if fix and abs(change) > SLACK:
                entry["volume_db"] = round(volume + change, 1)
                changed = True
        if changed:
            write_sounds(path, entries)
    for sound in sorted(loudness.keys() - played):
        judge(sound, [sound], 0.0)
    for problem in problems:
        print(f"{'FIXED' if fix and 'change volume_db' in problem else 'ERROR'}: {problem}")
    print(f"Loudness: {count} sounds, {len(problems)} problems")
    return 1 if problems and not fix else 0


if __name__ == "__main__":
    sys.exit(main())
