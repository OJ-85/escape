"""Check the optional Sprinter sheets against all the outfits and motion rules."""

import json
import struct
import sys
from pathlib import Path

from measure import measure


def check(root: Path) -> None:
    data = json.loads((root / "content/rigs/sprinter.json").read_text())
    layers = {"torso": "body", "head": "head", "leg": "legs"}
    manifest = json.loads((root / "assets/manifest/rendered_art_17.json").read_text())
    files = {entry["id"]: root / entry["path"] for entry in manifest}
    for clip in data["clips"]:
        name = clip["name"]
        stats = measure(name, dict(poses=clip["sockets"], seconds=clip["seconds"],
                                  loop=clip["mode"] in ("loop", "gait"), fps=clip["fps"],
                                  stride=clip["stride_m"], strike=clip["strike"]))
        # An injured Sprinter drags both boots for the entire crawl.
        if name == "crawl":
            if any(max(s["foot_l"][0], s["foot_r"][0]) >= -.2 for s in clip["sockets"]):
                raise ValueError("A dragging boot came forward")
            print(f"Crawl drag {stats['slide_m']} m")
        if stats["flags"] != (["slide"] if name == "crawl" else []):
            raise ValueError(f"{name}: {stats}")
        for group in data["looks"]["sets"]:
            layer = layers[group["pieces"][0]]
            for suffix in ("", "_web"):
                sizes = set()
                paintings = set()
                for look in group["looks"]:
                    variant = "_" + look if look else ""
                    key = f"other.rendered.sprinter.{name}.{layer}{variant}{suffix}"
                    image = files[key].read_bytes()
                    sizes.add(struct.unpack(">II", image[16:24]))
                    paintings.add(image)
                if len(sizes) != 1 or len(paintings) != len(group["looks"]):
                    raise ValueError(f"{name}: mismatched crops or duplicate {layer}{suffix}")
    print(f"Checked {len(data['clips'])} Sprinter clips at both sizes")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
