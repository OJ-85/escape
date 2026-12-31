"""Generate just the requested clips. Use an isolated output by default."""

import argparse
import hashlib
import json
import math
import re
import tempfile
from pathlib import Path

from atlas import save
from camera import Camera, ROOT
from model import Machine, Worker
from proof import Player, Husk


def load(path: Path, default: object) -> object:
    return json.loads(path.read_text()) if path.exists() else default


def write(path: Path, value: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    data = json.dumps(value, separators=(",", ":"), sort_keys=True) + "\n"
    if not path.exists() or path.read_text() != data:
        path.write_text(data)


def render(root: Path, model: type, name: str, item: str, selected: list[str]) -> None:
    manifest = root / f"assets/manifest/rendered_{item}.json"
    record = root / f"tools/artrender/hashes/{item}.json"
    rig_path = root / f"content/rigs/{name}.json"
    entries = {e["id"]: e for e in load(manifest, [])}
    hashes = load(record, {})
    rig = load(rig_path, {"id": "rig." + name})
    prefix = "sheet.rigs." + name
    rig["frames"] = prefix
    clips = {c["name"]: c for c in rig.get("clips", [])}
    with tempfile.TemporaryDirectory() as work:
        camera = Camera(model.layers, Path(work) / "passes.exr")
        for key in selected:
            actor = model(camera)
            mode, seconds, stride, strike = model.clips[key]
            fps = 12 if key == "idle" else 24
            ticks = math.ceil(seconds * fps)
            samples = ticks if mode in ("gait", "loop") else ticks + 1
            if mode in ("gait", "loop"):
                for i in range(-ticks * 2, 0):
                    actor.pose(key, (i % ticks) / ticks, seconds / ticks)
                    camera.count = 0
            poses, shots = [], []
            for i in range(samples):
                poses.append(actor.pose(key, i / ticks, seconds / ticks))
                shots.append(camera.shoot())
            frames = [{} for _ in shots]
            variants = getattr(model, "variants", {})
            partners = {**variants, **{v: k for k, v in variants.items()}}
            for part in model.layers:
                other = [shot[partners[part]] for shot in shots] if part in partners else None
                cells, records = save(root, name, key, part, [shot[part] for shot in shots], other)
                base = variants.get(part)
                for frame, cell in zip(frames, cells, strict=True):
                    if not base:
                        frame[part] = cell
                    elif frame[base] != cell:
                        raise ValueError(f"{part} does not fit {base}")
                for entry in records:
                    entries[entry["id"]] = entry
            clips[key] = dict(name=key, mode=mode, seconds=seconds, fps=fps, stride_m=stride,
                              strike=strike, frames=frames, sockets=poses)
    rig["clips"] = [clips[k] for k in sorted(clips)]
    write(rig_path, rig)
    index = f"assets/generated/rendered/{name}/index.json"
    write(root / index, {k: sorted(v["frames"][0]) for k, v in clips.items()})
    entries[prefix] = dict(id=prefix, path=index, type="other")
    records = [dict(entries[k], origin="generated", licence="project") for k in sorted(entries)]
    write(manifest, records)
    for entry in records:
        path = entry["path"]
        if path == index or any(path.startswith(f"assets/generated/rendered/{name}/{k}/") for k in selected):
            hashes[path] = hashlib.sha256((root / path).read_bytes()).hexdigest()
    for k in selected:
        data = json.dumps(clips[k], sort_keys=True).encode()
        hashes[f"content/rigs/{name}.json#{k}"] = hashlib.sha256(data).hexdigest()
    write(record, hashes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "build/artrender")
    parser.add_argument("--item", default="art_04")
    parser.add_argument("--model", default="worker", choices=["worker", "machine", "player", "husk"])
    parser.add_argument("--name")
    parser.add_argument("--only", action="append", help="clip name, repeatable")
    args = parser.parse_args()
    model = {"worker": Worker, "machine": Machine, "player": Player, "husk": Husk}[args.model]
    name = args.name or args.model
    if not re.fullmatch("[a-z][a-z0-9_]*", name) or not re.fullmatch("art_[0-9]+", args.item):
        parser.error("invalid rig name or item")
    keys = args.only or list(model.clips)
    if set(keys) - model.clips.keys():
        parser.error("unknown clip")
    render(args.out.resolve(), model, name, args.item, keys)
