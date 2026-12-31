"""Bake the ART-05 sandbox fixture in a disposable game checkout after ART-04 setup."""

import json
from math import pi, sin, tau
from pathlib import Path

import bpy  # Registers mathutils.
from mathutils import Quaternion, Vector
from model import Worker, Y, Z, curve, socket
from render import render


class DemoWorker(Worker):
    clips = dict(Worker.clips, idle=("loop", 1, 0, 0), aim=("loop", 1, 0, 0), dead=("hold", 1, 0, 0))

    def pose(self, clip: str, t: float, dt: float) -> dict:
        if clip in Worker.clips:
            return super().pose(clip, t, dt)
        # Reuse the extended glove for the aim test. For a fall, tip the skeleton forward
        # around the hips and lower it to the floor, then let its weight settle.
        angle = curve(t, (0, 0), (0.25, 0.19), (0.78, 1.6), (0.89, 1.46), (1, pi / 2)) if clip == "dead" else 0
        base = Z * 0.85
        rotation = Quaternion(Y, angle)

        def move(point: Vector) -> Vector:
            return rotation @ (point - base) + base - Z * (0.63 * sin(angle))

        original = self.volume

        def turned(layer: str, center: Vector, radii: tuple, colour: tuple, cell: int = 3,
                   rotation: Quaternion | None = None, **kwargs: object) -> None:
            original(layer, move(center), radii, colour, cell, Quaternion(Y, angle) * (rotation or Quaternion()), **kwargs)

        self.volume = turned
        stance = 0.46 if clip == "aim" else 0.04
        data = super().pose("attack_light", stance + 0.018 * sin(t * tau), dt)
        self.volume = original
        return {key: socket(move(Vector((x, -y, z))), -a) for key, (x, y, a, z) in data.items()}


if __name__ == "__main__":
    root = Path.cwd()
    path = root / "content/rigs/worker.json"
    baseline = json.loads((path.parent / "player.json").read_text())
    baseline["id"] = "rig.worker"
    path.write_text(json.dumps(baseline))
    render(root, DemoWorker, "worker", "art_04", list(DemoWorker.clips))
