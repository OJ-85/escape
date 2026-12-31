"""Audit the ART-07 release cut separately from the full art inventory."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE_WEB_BYTES = 57_645_620  # index.* in the Linux web export of beae174


def audit(plan: list[dict], shipped: dict[tuple[str, str], dict]) -> list[str]:
    expected = {(row["rig"], row["clip"]): row for row in plan if row["scope"] == "Current pack"}
    errors = []
    for key, clip in shipped.items():
        name = ".".join(key)
        if key not in expected:
            errors.append(f"{name} outside the release cut")
            continue
        row = expected[key]
        if (clip["mode"], clip["seconds"]) != (row["mode"], float(row["seconds"])):
            errors.append(f"{name} changed mode or duration")
        if len(clip["frames"]) != int(row["frames"]):
            errors.append(f"{name} changed frame count")
    return errors


def main() -> int:
    with (ROOT / "docs/art/proof_scope.csv").open(encoding="utf-8", newline="") as file:
        plan = list(csv.DictReader(file))
    shipped = {
        (path.stem, clip["name"]): clip
        for path in (ROOT / "content/rigs").glob("*.json")
        for clip in json.loads(path.read_text(encoding="utf-8")).get("clips", [])
    }
    errors = audit(plan, shipped)
    current = [row for row in plan if row["scope"] == "Current pack"]
    for item in sorted({row["item"] for row in current}):
        rows = [row for row in current if row["item"] == item]
        left = [r["clip"] for r in rows if (r["rig"], r["clip"]) not in shipped]
        print(item, f"{len(rows) - len(left)}/{len(rows)}", *left)
    poses = sum(len(c["frames"]) for c in shipped.values())
    print(f'{poses}/{sum(int(r["frames"]) for r in current)} poses in the release cut')
    web = ROOT / "build/web"
    if (web / "index.html").exists():
        extra = sum(p.stat().st_size for p in web.glob("index.*")) - BASE_WEB_BYTES
        print(f"Last web export added {extra / 1e6:.2f} MB")
        if extra >= 24_000_000:
            print("Review browser size before adding more assets.")
        if extra > 30_000_000:
            errors.append("Browser startup exceeds the ART-07 limit")
    for error in errors:
        print(error)
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())
