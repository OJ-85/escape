#!/usr/bin/env python3
"""Photograph Escape with software OpenGL or compare two saved sets offline."""

import argparse
import filecmp
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from html import escape
from pathlib import Path
from urllib.parse import quote

ROOT = Path(__file__).resolve().parents[3]
SCENE = "res://tools/art/capture/capture.tscn"


def take(folder: Path) -> None:
    start = time.monotonic()
    folder = folder.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    if any(folder.iterdir()):
        raise ValueError(f"{folder} is not empty. Choose a new folder for this set.")
    (folder / ".gdignore").touch()
    log = folder / "capture.log"
    engine = os.environ.get("GODOT", str(ROOT / ".tools/godot/godot"))
    command = [
        "xvfb-run", "-a", "-s", "-screen 0 1280x720x24",
        engine, "--path", str(ROOT), "--rendering-driver", "opengl3",
        "--audio-driver", "Dummy", "--fixed-fps", "60", "--resolution", "1280x720",
        SCENE, "--", str(folder),
    ]
    with tempfile.TemporaryDirectory() as home, log.open("w") as output:
        env = dict(os.environ, XDG_DATA_HOME=home, LIBGL_ALWAYS_SOFTWARE="1")
        run = subprocess.run(command, env=env, stdout=output, stderr=subprocess.STDOUT, timeout=600)
    text = log.read_text()
    if run.returncode or "Survey complete" not in text or "ERROR:" in text:
        raise ValueError(f"Capture failed. See {log}")
    report([folder], folder / "index.html")
    print(f"Captured in {time.monotonic() - start:.1f} seconds")


def read_set(folder: Path) -> dict:
    photos = json.loads((folder / "photos.json").read_text())
    if not photos or set(photos) != {p.stem for p in folder.glob("*.png")}:
        raise ValueError(f"Pictures and photos.json disagree in {folder}")
    return photos


def figure(folder: Path, page: Path, name: str, data: dict | None) -> str:
    label = escape(folder.name)
    if data is None:
        return f"<figure>{label} · Missing</figure>"
    src = quote(os.path.relpath(folder / (name + ".png"), page.parent))
    return (
        f'<figure><a href="{src}"><img loading="lazy" src="{src}" alt="{escape(name)}"></a>'
        f'<figcaption><b>{label}</b> · Brightness {data["brightness"]:.2f} / 255'
        f' · Near black {data["black"]:.2%}</figcaption></figure>'
    )


def report(folders: list[Path], page: Path) -> int:
    if page.suffix.lower() != ".html":
        raise ValueError("Choose an .html file for the report")
    sets = [read_set(folder) for folder in folders]
    names = list(dict.fromkeys(name for photos in sets for name in photos))
    sections, links = [], {}
    changes = 0
    for name in names:
        if not re.fullmatch(r"[a-z0-9_-]+", name):
            raise ValueError(f"Unexpected photo ID {name!r}")
        group = name.split("-")[0]
        links.setdefault(group, f'<a href="#{name}">{group.title()}</a>')
        status = ""
        if len(sets) == 2:
            if name not in sets[0]:
                status = "Added"
            elif name not in sets[1]:
                status = "Removed"
            elif not filecmp.cmp(*(f / (name + ".png") for f in folders), shallow=False):
                status = "Changed"
            else:
                status = "Identical"
            changes += status != "Identical"
        photos = "".join(figure(f, page, name, s.get(name)) for f, s in zip(folders, sets))
        title = name.replace("_", " ").replace("-", " · ").title()
        sections.append(
            f'<section id="{name}" class="{status}"><h2>{title} <small>{status}</small></h2>'
            f'<div>{photos}</div></section>'
        )
    summary = f"{len(names)} pictures"
    if len(sets) == 2:
        summary += f" · {changes} differences"
    page.parent.mkdir(parents=True, exist_ok=True)
    template = Path(__file__).with_name("report.html").read_text()
    page.write_text(
        template.replace("SUMMARY", summary)
        .replace("LINKS", "".join(links.values()))
        .replace("SECTIONS", "\n".join(sections))
    )
    print(f"{summary} — {page}")
    return changes


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("take").add_argument("folder", type=Path)
    compare = commands.add_parser("compare")
    compare.add_argument("before", type=Path)
    compare.add_argument("after", type=Path)
    compare.add_argument("-o", type=Path, default=Path("build/art-capture/compare.html"))
    compare.add_argument("--check", action="store_true", help="exit 1 for any difference")
    args = parser.parse_args()
    if args.command == "take":
        take(args.folder)
        return 0
    changes = report([args.before, args.after], args.o)
    return int(args.check and changes > 0)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        sys.exit(str(error))
