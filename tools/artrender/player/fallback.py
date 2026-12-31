"""Project traversal joints onto the puppet when an outfit has no frame sheets."""

import json
from math import atan2, cos, degrees, sin
from pathlib import Path


def project(row: dict) -> dict:
    cycle = row["mode"] == "gait"
    poses = list(row["sockets"])
    if cycle:
        poses.append(poses[0])
    tracks = []
    for part in ("hand_r", "hand_l", "torso", "head", "leg_l", "leg_r"):
        keys = []
        side = 1 if part.endswith("_r") else -1
        for index, frame in enumerate(poses):
            x, y, angle, _ = frame[part.replace("leg", "foot")]
            if part.startswith("hand"):
                # The arm solver adds the rotated rest position of each hand.
                tx, ty, turn, _ = frame["torso"]
                x -= tx + .32 * cos(turn) - side * .17 * sin(turn)
                y -= ty + .32 * sin(turn) + side * .17 * cos(turn)
                angle -= turn
            elif part.startswith("leg"):
                # This costume has a single leg sprite, with the pivot at its hip.
                # Follow the direction to the boot and keep the hip on the torso.
                tx, ty, _, _ = frame["torso"]
                dx, dy = x - tx, y - ty - .11 * side
                # During climbing the projected boot circles its hip. A rigid leg
                # folds out to that side and back, never through a full turn.
                if cycle:
                    dy = side * max(.10, side * dy)
                angle = atan2(dy, dx)
                x = tx + .06 + .085 * cos(angle)
                y = ty + .085 * sin(angle)
            elif part == "head":
                x -= .05
            phase = round(index / (len(poses) - 1), 4)
            rotation = degrees(angle)
            if keys:
                last = keys[-1][-1]
                rotation = last + (rotation - last + 180) % 360 - 180
            keys.append([phase, round(x, 3), round(y, 3), round(rotation, 2)])
        tracks.append(dict(target=part, keys=keys))
    result = dict(name=row["name"], mode="gait" if cycle else "action",
                  seconds=row["seconds"], tracks=tracks)
    if cycle:
        result["stride_m"] = row["stride_m"]
    return result


def update(path: Path) -> None:
    data = json.loads(path.read_text())
    clips = {c["name"]: c for c in data["animations"]}
    for row in data["clips"]:
        if row["name"] in ("vault", "jump", "climb", "mantle", "grapple", "dodge"):
            clips[row["name"]] = project(row)
    data["animations"] = list(clips.values())
    path.write_text(json.dumps(data, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    update(Path(__file__).resolve().parents[3] / "content/rigs/player.json")
