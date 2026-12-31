"""The hands pull the Husk forward. The feet follow a beat later."""

import hashlib
import json
import sys
import tempfile
from math import atan2, cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector
from PIL import Image

from artgen import palette as p
from atlas import save
from camera import Camera, ROOT
from model import Sockets, X, Y, Z, bend, curve, socket
from proof import Husk
from render import load, render, write

NEW = {"run": ("gait", .7, 1.5, 0), "climb": ("gait", 1, .84, 0)}
HEADS = ["head", "head_cap", "head_bald", "head_grey", "head_long"]


class Runner(Husk):
    clips = {**Husk.clips, **NEW}

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        if clip not in NEW:
            return super().pose(clip, t, dt)
        ladder = clip == "climb"
        # Lead with the left hand. Let the opposite shoulder hang.
        sway = sin(tau * (t + .13))
        twist = .29 * sway - .07
        turn = Quaternion(Z, twist)
        hips = Vector((-.078 if ladder else 0, -.052 * cos(tau * t),
                       .76 - .047 * sin(2 * tau * t)))
        chest = hips + Vector((.16 if ladder else .249, .055 * sway, .416))
        head = chest + turn @ Vector((.17, .013, .147 + .02 * sway))
        joints = dict(torso=socket(chest, twist), back=socket(chest - turn @ X * .21, twist),
                      head=socket(head, twist), mouth=socket(head + turn @ X * .13 - Z * .065))
        self.volume("legs", hips, (.16, .21, .13), p.DENIM)
        self.crown(head, twist)
        clothes = (("body", p.BRICK), ("body_coat", p.CLOTH_BLUE))
        for layer, colour in clothes:
            self.volume(layer, chest - Z * .16, (.19, .26, .32), colour, 3, turn, box=True)
            for k in range(-2, 3):
                self.volume(layer, chest + turn @ Vector((-.115, k * .079, .148)),
                            (.061, .016, .018), p.CLOTH_BROWN if layer == "body" else p.STEEL_DARK)
            self.volume(layer, chest + turn @ Vector((-.11, .13, .15)), (.092, .053, .049), p.BONE, 4)
        for sign, side in ((1, "l"), (-1, "r")):
            phase = (t + (0 if sign > 0 else .5)) % 1
            stance = .5 if ladder else .35
            stride = NEW[clip][2]
            step = stride * (stance / 2 - phase + curve(phase, (stance, 0), (1, 1)))
            lift = (.32 if ladder else .24) * sin(pi * max(0, phase - stance) / (1 - stance))
            foot = Vector((step, sign * .14, .075 + lift))
            hip = hips + Y * sign * .115
            knee = bend(hip, foot, X + Y * sign * .46, .46)
            self.bone("legs", hip, knee, .107, p.DENIM)
            self.bone("legs", knee, foot, .085, p.DENIM)
            self.volume("legs", foot + X * .055, (.155, .078, .073), p.LEATHER, box=True)
            shoulder = chest + turn @ (Y * sign * .25) - Z * (.038 * sign)
            if ladder:
                reach = Vector((.38 - sign * .135 * sway, sign * .075, .19 + .259 * sign * cos(tau*t)))
            else:
                reach = Vector((.39 - sign * .161 * cos(tau * (t + .1)), sign * .097,
                                -.27 - sign * .09 + .056 * sway))
            hand = shoulder + reach
            elbow = bend(shoulder, hand, Vector((-.55, .74 * sign, -1)), .345)
            angle = atan2(hand.y - elbow.y, hand.x - elbow.x) * .32
            for layer, colour in clothes:
                self.sleeve(layer, colour, shoulder, elbow, hand, angle, sign)
            joints["foot_" + side] = socket(foot)
            joints["knee_" + side] = socket(knee)
            joints["hand_" + side] = socket(hand, angle)
            joints["elbow_" + side] = socket(elbow)
        return joints


class Faces(Runner):
    """Reuse the exact neck transform, including pitch and yaw on a fall."""

    def __init__(self, camera: Camera):
        self.column = "head"

        def expose(layer, *args, **kwargs):
            if layer == "head":
                camera.volume(self.column, *args, **kwargs)

        self.volume = expose

    def crown(self, head: Vector, twist: float) -> None:
        self.column = "head"
        super().crown(head, twist)
        for self.column in HEADS[1:]:
            turn = Quaternion(Z, twist)
            self.volume("head", head, (.145, .119, .159), p.BONE_SHADE, 4)
            self.volume("head", head + turn @ (X * .09), (.074, .105, .13), p.BONE, 4)
            self.volume("head", head + turn @ (X * .151), (.04, .028, .077), p.BONE, 4)
            for s in (-1, 1):
                self.volume("head", head + turn @ Vector((-.018, s * .119, .042)),
                            (.052, .028, .051), p.BONE, 4)
            if self.column == "head_bald":
                self.volume("head", head + Z * .058, (.138, .119, .127), p.BONE, 4)
                for k in range(3):
                    self.volume("head", head + Vector((-.04 + k * .026, .035, .18)),
                                (.012, .029, .008), p.BRUISE, 4)
            elif self.column == "head_cap":
                self.volume("head", head - X * .012 + Z * .109, (.147, .129, .105), p.JACKET_DARK)
                self.volume("head", head + turn @ Vector((.143, 0, .108)),
                            (.071, .125, .019), p.JACKET, 3, turn)
                self.volume("head", head + Z * .214, (.021, .021, .012), p.STEEL_DARK)
            else:
                long = self.column == "head_long"
                for i in range(-3, 4):
                    rot = turn @ Quaternion(Z, i * .435)
                    hair = Vector((-.128 if long else -.093, 0, .121))
                    self.volume("head", head + rot @ hair, (.15 if long else .079, .052, .055),
                                p.WOOD_DARK if long else p.STEEL, 4, rot)


def heads(selected):
    path = ROOT / "content/rigs/husk.json"
    manifest = ROOT / "assets/manifest/rendered_art_07.json"
    ledger = ROOT / "tools/artrender/hashes/art_07.json"
    data = load(path, {})
    entries = {e["id"]: e for e in load(manifest, [])}
    hashes = load(ledger, {})
    with tempfile.TemporaryDirectory() as work:
        camera = Camera(HEADS, Path(work) / "heads.exr")
        for clip in data["clips"]:
            name = clip["name"]
            if name not in selected:
                continue
            actor = Faces(camera)
            ticks = len(clip["frames"]) - (clip["mode"] not in ("gait", "loop"))
            shots, bounds = [], []
            for i, joints in enumerate(clip["sockets"]):
                pose = actor.pose(name, i / ticks, clip["seconds"] / ticks)
                if pose["head"] != joints["head"]:
                    raise ValueError(f"{name}: wrong neck at {i}")
                shot = camera.shoot()
                shots.append(shot)
                # All five heads need the same cell, even the cap and loose hair.
                union = shot["head"][0]
                for layer in HEADS[1:]:
                    union = Image.alpha_composite(union, shot[layer][0])
                bounds.append((union,))
            for layer in HEADS:
                cells, records = save(ROOT, "husk", name, layer, [s[layer] for s in shots], bounds)
                for frame, cell in zip(clip["frames"], cells, strict=True):
                    if layer == "head":
                        frame["head"] = cell
                    elif frame["head"] != cell:
                        raise ValueError(f"{layer}: mismatched head cell")
                for entry in records:
                    relative = entry["path"]
                    entries[entry["id"]] = dict(entry, origin="generated", licence="project")
                    hashes[relative] = hashlib.sha256((ROOT / relative).read_bytes()).hexdigest()
            digest = hashlib.sha256(json.dumps(clip, sort_keys=True).encode()).hexdigest()
            hashes["content/rigs/husk.json#" + name] = digest
    write(manifest, [entries[k] for k in sorted(entries)])
    write(ledger, hashes)
    write(path, data)


if __name__ == "__main__":
    selected = sys.argv[1:] or list(Runner.clips)
    if set(selected) - Runner.clips.keys():
        raise SystemExit("Unknown Husk movement")
    if motions := [key for key in selected if key in NEW]:
        render(ROOT, Runner, "husk", "art_07", motions)
    heads(selected)
