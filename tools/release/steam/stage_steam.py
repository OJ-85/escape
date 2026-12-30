#!/usr/bin/env python3
"""Makes a copy of the project for Steam: python3 stage_steam.py <project> <copy> <addon> <version>

The copy has the GodotSteam library and the number of the game at Steam. The project itself has
neither, so every other build stays free of Steam. Without a number the game never asks for Steam.
"""

import json
import re
import shutil
import sys
from pathlib import Path

import steam_config as steam

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "demo"))

from stage import copy_project  # noqa: E402

PLATFORMS = ("linux", "windows")


def add_library(copy: Path, addon: Path) -> None:
    """Only for the systems we ship, and without the versions for debugging."""
    target = copy / "addons/godotsteam"
    shutil.copytree(addon, target)
    listing = next(target.glob("*.gdextension"))
    kept = []
    for line in listing.read_text().splitlines():
        name = line.split("=")[0].strip()
        if "=" in line and re.match(r"(macos|android|ios|web|linux|windows)\b", name):
            if name.split(".")[0] not in PLATFORMS or "64" not in name or "arm64" in name:
                continue
        kept.append(line)
    listing.write_text("\n".join(kept) + "\n")


def set_version(copy: Path, version: str) -> None:
    project = copy / "project.godot"
    text, count = re.subn(r'(?m)^config/name=.*$', rf'\g<0>\nconfig/version="{version}"', project.read_text())
    if count != 1:
        sys.exit("project.godot has no config/name")
    project.write_text(text)


def main() -> None:
    project, copy, addon = (Path(argument).resolve() for argument in sys.argv[1:4])
    copy.mkdir(parents=True)
    copy_project(project, copy)
    add_library(copy, addon)
    set_version(copy, sys.argv[4])
    (copy / "content/tuning/steam.json").write_text(json.dumps({"app_id": steam.read()["app_id"]}) + "\n")


if __name__ == "__main__":
    main()
