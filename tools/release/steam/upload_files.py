#!/usr/bin/env python3
"""Writes the build script for SteamPipe: python3 upload_files.py <build/steam> preview|upload

Prints its path. Stops when a number from Steamworks is missing.
"""

import sys
from pathlib import Path

import steam_config as steam


def app_build(config: dict, folder: Path, version: str, preview: bool) -> str:
    depots = {
        str(number): {
            "ContentRoot": str(folder / platform),
            "FileMapping": {"LocalPath": "*", "DepotPath": ".", "Recursive": "1"},
            "FileExclusion": "*.log",
        }
        for platform, number in config["depots"].items()
    }
    return steam.vdf(
        "AppBuild",
        {
            "AppID": config["app_id"],
            "Desc": version,
            "Preview": int(preview),
            "SetLive": "" if preview else config["branch"],
            "ContentRoot": str(folder),
            "BuildOutput": str(folder / "steampipe"),
            "Depots": depots,
        },
    )


def problems(config: dict, folder: Path) -> list[str]:
    found = [f"{name} is not filled in in tools/release/steam/steam.json" for name in steam.missing_numbers(config)]
    if config["branch"] in ("", "default", "public"):
        found.append("the branch in steam.json must be a private one, never the one that players get")
    for platform in config["depots"]:
        if not any((folder / platform).glob("escape*")):
            found.append(f"there is no build for {platform}: run tools/release/steam/build.sh")
    version = folder / "version.txt"
    if version.exists() and version.read_text().strip().endswith("-changed"):
        found.append("the build has changes that are not committed")
    return found


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    config = steam.read()
    found = problems(config, folder)
    if found:
        sys.exit("\n".join(["Nothing was uploaded:"] + [f"- {line}" for line in found]))
    script = folder / "app_build.vdf"
    (folder / "steampipe").mkdir(exist_ok=True)
    version = (folder / "version.txt").read_text().strip()
    script.write_text(app_build(config, folder, version, sys.argv[2] != "upload"))
    print(script)


if __name__ == "__main__":
    main()
