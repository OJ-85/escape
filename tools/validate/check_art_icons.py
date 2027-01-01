"""Check inventory pictures in the full catalogue and exercise the demo cutter on their paths."""

import json
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/release/demo"))
sys.dont_write_bytecode = True

import content_cut as cut  # noqa: E402


def demo_icons(entries: list[dict], used: set[str]) -> set[str]:
    # The cutter deletes files. Give it empty placeholders in a private copy.
    with TemporaryDirectory() as work:
        root = Path(work)
        manifest = root / "assets/manifest/icons.json"
        manifest.parent.mkdir(parents=True)
        manifest.write_text(json.dumps(entries))
        for entry in entries:
            path = root / entry["path"]
            if not path.resolve().is_relative_to(root.resolve()):
                raise SystemExit(f"Invalid asset path: {entry['path']}")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        cut.cut_assets(root, used)
        return {entry["id"] for entry in json.loads(manifest.read_text())}


def main() -> None:
    definitions = cut.Definitions(ROOT / "content")
    kept, pulled = definitions.choose()
    pictures = {
        record["id"]: record
        for manifest in (ROOT / "assets/manifest").glob("*.json")
        for record in json.loads(manifest.read_text())
        if record["id"].startswith("icon.")
    }
    owners = {}
    used = set()
    for name, origin in definitions.origin.items():
        if origin.parts[0] != "items":
            continue
        icon = definitions.defs[name]["icon"]
        if icon not in pictures:
            raise SystemExit(f"{name} has no picture for {icon}")
        data = (ROOT / pictures[icon]["path"]).read_bytes()
        if data in owners:
            raise SystemExit(f"{name} shares its picture with {owners[data]}")
        owners[data] = name
        if name in kept:
            region = origin.stem.removesuffix("_finds")
            if region != origin.stem and region in cut.LATER and name not in pulled:
                raise SystemExit(f"{name} from {origin} would ship in the demo")
            used.add(icon)
    shipped = demo_icons(list(pictures.values()), used)
    if used - shipped:
        raise SystemExit(f"Demo items lost their icons: {sorted(used - shipped)}")
    extra = {key for key in shipped - used if key.startswith("icon.own.")}
    if extra:
        raise SystemExit(f"Unused regional items in the demo: {sorted(extra)}")
    print(f"Checked {len(owners)} distinct item pictures, {len(used)} used in the demo")


if __name__ == "__main__":
    main()
