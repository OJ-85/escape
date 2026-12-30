#!/usr/bin/env python3
"""Makes what has to be typed or uploaded into Steamworks, in build/steam/kit.

    tools/release/steam/kit.sh

achievements.md and badges/ for the achievements page, rich_presence_english.txt for the Rich
Presence page, and cloud.md for the Steam Cloud page.
"""

import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

import steam_config as steam

SIZE = 256
GROUND = (24, 25, 27)
GLOW = (92, 74, 44)
EDGE = (201, 160, 84)
LOCKED_EDGE = (74, 74, 76)
# Text parameters whose value is itself the name of a text.
KEYS_IN = {"region": "regions"}


def assets() -> dict[str, Path]:
    found = {}
    for manifest in (steam.ROOT / "assets/manifest").glob("*.json"):
        found.update({item["id"]: steam.ROOT / item["path"] for item in json.loads(manifest.read_text())})
    return found


def badge(picture: Path, locked: bool) -> Image.Image:
    """The picture in a pool of light, framed. Locked, it is a shape in the dark."""
    ground = Image.new("RGB", (SIZE, SIZE), GROUND)
    if not locked:
        light = Image.new("L", (SIZE, SIZE), 0)
        ImageDraw.Draw(light).ellipse((36, 36, SIZE - 36, SIZE - 36), fill=230)
        ground.paste(Image.new("RGB", (SIZE, SIZE), GLOW), mask=light.filter(ImageFilter.GaussianBlur(34)))
    thing = Image.open(picture).convert("RGBA")
    thing = thing.crop(thing.getbbox())
    share = 176 / max(thing.size)
    size = (max(1, round(thing.width * share)), max(1, round(thing.height * share)))
    thing = thing.resize(size, Image.Resampling.LANCZOS)
    at = ((SIZE - thing.width) // 2, (SIZE - thing.height) // 2)
    shape = thing.getchannel("A")
    if locked:
        grey = ImageEnhance.Brightness(thing.convert("L").convert("RGB")).enhance(0.45)
        ground.paste(grey, at, shape)
    else:
        ground.paste((8, 8, 9), (at[0] + 5, at[1] + 7), shape.filter(ImageFilter.GaussianBlur(4)))
        ground.paste(thing.convert("RGB"), at, shape)
    frame = ImageDraw.Draw(ground)
    frame.rectangle((0, 0, SIZE - 1, SIZE - 1), outline=LOCKED_EDGE if locked else EDGE, width=6)
    return ground


def achievements(out: Path) -> None:
    text, pictures = steam.texts(), assets()
    folder = out / "badges"
    folder.mkdir()
    lines = [
        "# Achievements", "",
        "One row for each achievement on the page Stats & Achievements. The API name has to be",
        "exactly this. `Set by` stays on Client.", "",
        "| API name | Name | Description | Hidden | Badge | Badge when locked |",
        "| --- | --- | --- | --- | --- | --- |",
    ]
    tiles = []
    for item in steam.achievements():
        name = steam.api_name(item["id"])
        for locked, ending in ((False, ""), (True, "_locked")):
            tile = badge(pictures[item["picture"]], locked)
            tile.save(folder / f"{name.lower()}{ending}.jpg", quality=95)
            tiles.append(tile)
        hidden = "yes" if item.get("secret") else "no"
        lines.append(
            f"| `{name}` | {text[item['name_key']]} | {text[item['text_key']]} | {hidden}"
            f" | `{name.lower()}.jpg` | `{name.lower()}_locked.jpg` |"
        )
    (out / "achievements.md").write_text("\n".join(lines) + "\n")
    overview(tiles).save(out / "badges_overview.png")


def overview(tiles: list[Image.Image], columns: int = 10, size: int = 128) -> Image.Image:
    rows = -(-len(tiles) // columns)
    page = Image.new("RGB", (columns * (size + 8), rows * (size + 8)), (12, 12, 13))
    for index, tile in enumerate(tiles):
        at = (index % columns * (size + 8) + 4, index // columns * (size + 8) + 4)
        page.paste(tile.resize((size, size), Image.Resampling.LANCZOS), at)
    return page


def presence(out: Path) -> None:
    text = steam.texts()

    def in_place(name: str) -> str:
        return f"{{#{name}_%{name}%}}" if name in KEYS_IN else f"%{name}%"

    def in_steam(line: str) -> str:
        return re.sub(
            r"\{(\w+)\}", lambda found: in_place(found[1]), line
        )

    lines = [key for key in text if key.startswith("presence.")]
    tokens = {"#" + steam.token(key): in_steam(text[key]) for key in lines}
    for name, kind in KEYS_IN.items():
        for item in steam.definitions(kind):
            tokens[f"#{name}_{steam.token(item['name_key'])}"] = text[item["name_key"]]
    (out / "rich_presence_english.txt").write_text(steam.vdf("lang", {"Language": "english", "Tokens": tokens}))


def cloud(out: Path) -> None:
    config = steam.read()["cloud"]
    lines = [
        "# Steam Cloud", "",
        f"Byte quota per user: {config['megabytes'] * 1000 * 1000}. Files per user: {config['files']}.",
        "Leave \"Enable cloud support for developers only\" on until it was tried on two computers.", "",
        "Auto-Cloud root paths, all with OS \"All OSes\" and without subfolders:", "",
        "| Root | Subdirectory | Pattern |", "| --- | --- | --- |",
    ]
    for entry in config["synced"]:
        folder = "/".join(part for part in (config["folder"], entry["subfolder"]) if part)
        lines.append(f"| WinAppDataRoaming | `{folder}` | `{entry['pattern']}` |")
    lines += [
        "", "One root override, so that Linux and the Steam Deck use the same files:", "",
        "| Original root | OS | New root | Add or replace path |", "| --- | --- | --- | --- |",
        "| WinAppDataRoaming | Linux | LinuxXdgDataHome | nothing |", "",
        "These files stay on each computer:", "",
    ]
    lines += [f"- `{name}` {why}." for name, why in config["stays"].items()]
    (out / "cloud.md").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    target = Path(sys.argv[1])
    achievements(target)
    presence(target)
    cloud(target)
    print(f"The kit for Steamworks is in {target}")
