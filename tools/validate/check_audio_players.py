"""Keeps sound players where game/audio/audio_mix_lock.gd protects them from an engine crash."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PLAYER = re.compile(r"AudioStreamPlayer(2D|3D)?\b")
VOLUME = re.compile(r"player(s\[\w+\])?\.volume_(db|linear) *=")
# audio_voice.gd sets the volume of positional players, which only takes effect in their step.
VOLUME_ALLOWED = {"audio_mix_lock.gd", "audio_voice.gd"}


def main() -> int:
    problems = []
    for path in sorted((ROOT / "game").rglob("*")):
        if path.suffix not in (".gd", ".tscn"):
            continue
        name = path.relative_to(ROOT).as_posix()
        text = path.read_text(encoding="utf-8")
        if not name.startswith("game/audio/"):
            if PLAYER.search(text):
                problems.append(f"{name} has its own sound player. Use Services.audio.")
            continue
        if "AudioStreamPlayer2D.new()" in text and "AudioMixLock.PLAYERS" not in text:
            problems.append(f"{name} makes positional players without AudioMixLock.PLAYERS")
        for number, line in enumerate(text.splitlines(), 1):
            if VOLUME.search(line) and path.name not in VOLUME_ALLOWED and "unlocked:" not in line:
                problems.append(f"{name}:{number} must use AudioMixLock.set_volume")
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Sound players: {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
