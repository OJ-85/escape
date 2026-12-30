#!/usr/bin/env python3
"""Makes a copy of the project that holds only the demo: python3 stage.py <project> <copy>

Everything of later acts is taken out of the copy, not just locked, so it is not in the download
either. The project itself is not touched.
"""

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import content_cut as cut

HERE = Path(__file__).resolve().parent
NAME = "Escape Demo"
# What the export leaves out anyway. The bot comes along for the test build.
SKIPPED = ("docs/", "tests/", "tools/", "addons/gut/", ".github/")
BOT = ("tools/bot/", "tools/playthrough/", "tests/scenario/den_mother/den_mother_tactics.gd")
OWN_SCRIPTS = ("demo_menu.gd", "demo_ending.gd", "demo_more_screen.gd")


def copy_project(project: Path, copy: Path) -> None:
    listed = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=project, check=True, capture_output=True, text=True,
    ).stdout.split("\0")
    for name in listed:
        if not name or name.startswith(SKIPPED) and not name.startswith(BOT):
            continue
        source = project / name
        if source.is_file():
            (copy / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, copy / name)
    # Spares importing every picture and sound again.
    shutil.copytree(project / ".godot" / "imported", copy / ".godot" / "imported")


def add_own_files(copy: Path) -> None:
    target = copy / "game/demo"
    target.mkdir()
    for script in OWN_SCRIPTS:
        shutil.copy2(HERE / script, target / script)
    bot = copy / "tools/release/demo"
    bot.mkdir(parents=True)
    for file in HERE.glob("demo_playthrough*"):
        shutil.copy2(file, bot / file.name)
    scenes = [
        {"id": "main_menu", "script": "res://game/demo/demo_menu.gd", "order": 100},
        {"id": "ending", "script": "res://game/demo/demo_ending.gd", "order": 100},
    ]
    (copy / "content/extensions/scenes/demo.json").write_text(json.dumps({"entries": scenes}))


def set_names(copy: Path, name: str) -> None:
    project = copy / "project.godot"
    changed = project.read_text()
    # Its own folder, because a save from Brennock cannot be opened here.
    for setting in ("config/name", "config/custom_user_dir_name"):
        changed, count = re.subn(rf'(?m)^{setting}=.*$', f'{setting}="{name}"', changed)
        if count != 1:
            sys.exit(f"project.godot has no {setting}")
    project.write_text(changed)
    presets = copy / "export_presets.cfg"
    changed = presets.read_text().replace('="Escape"', f'="{name}"')
    presets.write_text(changed)


def main() -> None:
    project, copy = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    copy.mkdir(parents=True)
    copy_project(project, copy)

    definitions = cut.Definitions(copy / "content")
    kept, pulled = definitions.choose()
    definitions.write(kept)
    for folder in ("content/locations", "content/regions/_plans"):
        for region in (copy / folder).iterdir():
            if region.name in cut.LATER:
                shutil.rmtree(region)
    for file in (copy / "content/extensions").rglob("*.json"):
        if cut.is_later(file.relative_to(copy / "content/extensions")):
            file.unlink()
    add_own_files(copy)
    used = cut.words_in([copy / "content", copy / "game"])
    texts = cut.cut_texts(copy / "content/text", used)
    saved = cut.cut_assets(copy, used)
    set_names(copy, NAME)

    print(f"Kept {len(kept)} of {len(definitions.defs)} definitions.")
    print(f"Kept from later acts, because act 1 names them: {', '.join(sorted(pulled)) or 'nothing'}")
    print(f"Took out {texts} texts and {saved / 1e6:.0f} MB of pictures and sound.")


if __name__ == "__main__":
    main()
