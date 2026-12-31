"""Checks that blows land on the picture when they land in the game.

A rig's blow says at which share of the clip it strikes, and the game stretches the clip so that
this falls on the end of the wind-up. So the share has to be right: the first hand must be at its
furthest within a twentieth of a second of the moment the damage starts.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIMIT_S = 0.05


def read_all(folder: str) -> list[dict]:
    found = []
    for path in sorted((ROOT / folder).rglob("*.json")):
        if path.parent.name != "_schema":
            data = json.loads(path.read_text(encoding="utf-8"))
            found += data if isinstance(data, list) else [data]
    return found


def reach_share(clip: dict) -> float:
    """The share of the clip at which the first hand has reached furthest forward."""
    if "sockets" in clip:
        poses = clip["sockets"]
        if len(poses) < 2:
            return -1.0
        reach = [max((pos[0] for hand, pos in frame.items() if hand.startswith("hand")), default=-1)
                 for frame in poses]
        return reach.index(max(reach)) / (len(poses) - 1) if max(reach) > 0.05 else -1.0
    peaks = []
    for track in clip["tracks"]:
        if track["target"].startswith("hand"):
            furthest = max(track["keys"], key=lambda key: key[1])
            if furthest[1] > 0.05:
                peaks.append(furthest[0])
    return min(peaks) if peaks else -1.0


def lag(clip: dict, windup: float, after: float) -> float:
    """Seconds from the start of the damage to the furthest reach. Mirrors ArtRig.swing."""
    strike, reach = clip["strike"], reach_share(clip)
    if reach <= strike:
        return windup * (reach / strike - 1.0)
    return after * (reach - strike) / (1.0 - strike)


def problem(rig: str, clip: dict | None, who: str, windup: float, after: float) -> list[str]:
    if clip is None or not clip.get("strike"):
        return [f"{rig} needs a blow with a 'strike' for {who}"]
    if reach_share(clip) < 0.0:
        return [f"{rig} {clip['name']}: no hand reaches forward"]
    off = lag(clip, windup, after)
    if abs(off) <= LIMIT_S:
        return []
    return [f"{rig} {clip['name']} for {who}: the hand arrives {off:+.2f} s from the damage"]


def rig_of(scene: str) -> str:
    text = (ROOT / scene.removeprefix("res://")).read_text(encoding="utf-8")
    return text.split('rig_id = &"')[1].split('"')[0]


def main() -> int:
    clips = {rig["id"]: {a["name"]: a for a in rig["animations"] + rig.get("clips", [])} for rig in read_all("content/rigs")}
    lines = []
    source = (ROOT / "game/infected/enemy_def.gd").read_text(encoding="utf-8")
    usual = {key: float(value) for key, value in re.findall(r"var (attack_\w+_s): float = (\S+)", source)}
    for enemy in read_all("content/enemies"):
        # People swing with a moveset, which is checked below.
        if not enemy.get("visual"):
            continue
        rig = rig_of(enemy["visual"])
        times = usual | {key: enemy[key] for key in usual if key in enemy}
        after = times["attack_active_s"] + times["attack_recover_s"]
        windup = times["attack_windup_s"]
        lines += problem(rig, clips[rig].get("attack"), enemy["id"], windup, after)
    tuning = json.loads((ROOT / "content/tuning/combat.json").read_text(encoding="utf-8"))
    for name, moves in tuning["movesets"].items():
        for move, clip in moves["traits"]["swings"].items():
            after = moves[move]["active_seconds"] + moves[move]["recovery_seconds"]
            who = f"{name} {move}"
            windup = moves[move]["windup_seconds"]
            lines += problem("rig.player", clips["rig.player"].get(clip), who, windup, after)
    for line in lines:
        print(f"ERROR: {line}")
    print(f"Swings: {len(lines)} problems")
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main())
