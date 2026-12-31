"""Audit baked frames and their sockets with the standard library alone."""

import hashlib
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = "assets/generated/rendered"


def check(root: Path) -> None:
    expected, records = {}, {}
    for manifest in (root / "assets/manifest").glob("rendered_*.json"):
        item = manifest.stem.removeprefix("rendered_")
        hashes = json.loads((root / "tools/artrender/hashes" / f"{item}.json").read_text())
        for entry in json.loads(manifest.read_text()):
            path = entry["path"]
            if path in records or not path.startswith(BASE + "/"):
                raise ValueError(f"{path}: duplicate or misplaced sheet")
            records[path] = entry["id"]
            expected[path] = hashes.pop(path)
        for key, digest in hashes.items():
            if "#" not in key or key in expected:
                raise ValueError(f"unclaimed or duplicate hash {key}")
            expected[key] = digest
    found = {}
    for path in (root / BASE).rglob("*"):
        if not path.is_file():
            continue
        if path.suffix == ".import":
            if not path.with_suffix("").is_file() or "mipmaps/generate=true" not in path.read_text().splitlines():
                raise ValueError(f"{path}: orphan or missing mipmaps")
            continue
        relative = str(path.relative_to(root))
        found[relative] = hashlib.sha256(path.read_bytes()).hexdigest()
        if path.suffix == ".png" and not Path(str(path) + ".import").is_file():
            raise ValueError(f"{relative}: missing import")
    for path in (root / "content/rigs").glob("*.json"):
        data = json.loads(path.read_text())
        if "frames" not in data and "clips" not in data:
            continue
        prefix = "sheet.rigs." + path.stem
        folder = f"{BASE}/{path.stem}"
        if data["frames"] != prefix or records[folder + "/index.json"] != prefix:
            raise ValueError(f"{path}: wrong sheet ID")
        for clip in data["clips"]:
            name = clip["name"]
            key = f"{path.relative_to(root)}#{name}"
            if key in found or not clip["frames"] or len(clip["sockets"]) != len(clip["frames"]):
                raise ValueError(f"{key}: duplicate or incomplete clip")
            found[key] = hashlib.sha256(json.dumps(clip, sort_keys=True).encode()).hexdigest()
            for layer in clip["frames"][0]:
                base = f"{folder}/{name}/{layer}"
                for suffix in ("", "_web"):
                    if records[base + suffix + ".tres"] != f"{prefix}.{name}.{layer}{suffix}":
                        raise ValueError(f"{key}: wrong layer ID")
                    for part in ("", "_n", "_s"):
                        with (root / (base + suffix + part + ".png")).open("rb") as stream:
                            w, h = struct.unpack(">II", stream.read(24)[16:])
                        divisor = (2 if suffix else 1) * (2 if part else 1)
                        if divisor == 1:
                            width, height = w, h
                        if (w * divisor, h * divisor) != (width, height):
                            raise ValueError(f"{key}: wrong channel dimensions")
                for frame in clip["frames"]:
                    x, y, w, h, dx, dy = frame[layer]
                    if min(x, y, width - x - w, height - y - h) < 8 or min(w, h) <= 0:
                        raise ValueError(f"{key}: frame outside gutter")
    for key in sorted(expected.keys() | found.keys()):
        if key not in expected or key not in found or expected[key] != found[key]:
            raise ValueError(f"{key}: missing file, unrecorded file or SHA-256 mismatch")
    print(f"Verified {len(found)} rendered files and clips")


if __name__ == "__main__":
    try:
        check(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT)
    except (OSError, ValueError, TypeError, KeyError, struct.error) as error:
        raise SystemExit(f"Render: {error}") from error
