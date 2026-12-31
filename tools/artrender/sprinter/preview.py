"""Bake the Sprinter for an isolated review project, outside the 30-clip download."""

import argparse
import csv
import hashlib
import json
import tempfile
from math import atan2, ceil, cos, pi, radians, sin, tau
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector
from PIL import Image

from artgen import palette as p
from atlas import save
from camera import Camera, ROOT
from model import Worker, X, Y, Z, bend, curve, socket
from render import write
from tracks import RIG

GROUPS = {"body": ["body", "body_jersey", "body_shirt", "body_hoodie"],
          "head": ["head", "head_tail", "head_shaved"], "legs": ["legs", "legs_bare"]}
FABRIC = [p.CLOTH_GREEN, p.BRICK, p.CLOTH_BROWN, p.CLOTH_BLUE]


def sample(keys, t):
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            f = curve(t, (a[0], 0), (b[0], 1))
            return tuple(x + f * (y - x) for x, y in zip(a[1:], b[1:], strict=True))
    return keys[-1][1:]


class Sprinter(Worker):
    def pose(self, name, tracks, t, stride):
        at = {tr["target"]: sample(tr["keys"], t) for tr in tracks}
        fast = name in ("chase", "run")
        landing = name in ("skid", "miss", "stagger")
        prone = 1 if name == "crawl" else 0
        if name.startswith("dead") or name == "knocked_down":
            prone = curve(t, (0, 0), (.21, .03), (.75, 1), (.86, .94), (1, 1))
        if name == "rise":
            prone = curve(t, (0, 1), (.25, .92), (.84, 0))
        up = 0
        if name in ("leap", "vault", "window"):
            up = curve(t, (0, 0), (.18, -.19), (.51, .4), (.83, -.17), (1, 0))
        if fast:
            up = -.076 * cos(tau * (2 * t - .22))
        if landing:
            up = -.21 * sin(pi * t)
        hips = Vector((0, 0, (.78 + up) * (1 - prone) + .13 * prone))
        x, y, angle = at.get("torso", (0, 0, 0))
        turn = Quaternion(Z, -radians(angle))
        reverse = -1 if name in ("dead_back", "dead_blast") else 1
        chest = hips + Vector((x * (1 - prone) + reverse * .39 * prone + .09,
                               -y, (.443 - .6 * x) * (1 - prone)))
        hx, hy, yaw = at.get("head", (0, 0, 0))
        neck = Vector((.225 + hx - x, -hy * .58, .195 - .33 * hx))
        head = chest + neck.lerp(X * reverse * .31, prone)
        face = Quaternion(Z, -radians(yaw))
        self.skull(head, face, t)
        joints = dict(head=socket(head, -radians(yaw)), mouth=socket(head + face @ X * .12),
                      torso=socket(chest, -radians(angle)), back=socket(chest - turn @ X * .15))
        for layer, cloth in zip(GROUPS["body"], FABRIC, strict=True):
            self.bone(layer, hips, chest, .155, cloth)
            self.volume(layer, chest, (.159, .218, .156), cloth, 3, turn)
            if layer == "body_hoodie":
                self.volume(layer, chest - turn @ X * .113 + Z * .085,
                            (.14, .21, .103), p.STEEL_DARK, 3, turn)
            if layer == "body_jersey":
                for i in (-1, 1):
                    self.volume(layer, chest + turn @ Y * i * .09 + Z * .125,
                                (.106, .024, .027), p.BONE, 3, turn, box=True)
            if layer == "body_shirt":
                self.bone(layer, chest + Z * .14, hips - Y * .082, .026, p.LEATHER)
        for side, sign in (("l", 1), ("r", -1)):
            phase = (t + (.5 if sign < 0 else 0)) % 1
            if stride and not prone:
                stance = (.185 if fast else .45) - (.027 if sign < 0 else 0)
                step = stride * (stance * .5 - phase + curve(phase, (stance, 0), (1, 1)))
                lift = (.38 if fast else .17) * sin(pi * max(0, phase - stance) / (1 - stance))
                foot = Vector((step, sign * .095, .072 + lift))
            else:
                fx, fy, _ = at.get("leg_" + side, (0, 0, 0))
                foot = Vector((fx - .06, sign * .117 - fy, .073 + max(0, up)))
                foot = foot.lerp(Vector((-.69 * reverse, sign * .179, .076)), prone)
            hip = hips + Y * sign * .089
            knee = bend(hip, foot, X + Y * sign * (.07 + prone), .451)
            for layer in GROUPS["legs"]:
                self.bone(layer, hip, knee, .094, p.DENIM)
                calf = p.DENIM if layer == "legs" else p.BONE_SHADE
                self.bone(layer, knee, foot, .07, calf)
                self.volume(layer, foot + X * .046, (.132, .069, .064), p.LEATHER, box=True)
            shoulder = chest + turn @ Y * sign * .203
            dx, dy, _ = at.get("hand_" + side, (0, 0, 0))
            reach = Vector((.31 + dx, sign * .085 - dy, -.32))
            if fast:
                reach.x -= .16 if name == "run" else 0
                reach.z += .14 * cos(tau * (phase + .16))
            if name in ("attack", "attack_b", "door", "leap"):
                reach.z += .27 * sin(pi * t)
            if name == "climb":
                reach.z = sign * .383 * cos(tau * t)
            reach.z = max(reach.z, .086 - shoulder.z)
            hand = shoulder + reach
            elbow = bend(shoulder, hand, Vector((-.58, .73 * sign, -.93)), .32)
            palm = atan2(hand.y - elbow.y, hand.x - elbow.x)
            for layer, cloth in zip(GROUPS["body"], FABRIC, strict=True):
                self.bone(layer, shoulder, elbow, .078, cloth)
                long = layer == "body_hoodie"
                self.bone(layer, elbow, hand, .061, cloth if long else p.BONE_SHADE)
                self.volume(layer, hand, (.065, .061, .044), p.BONE, 4)
                for digit in range(4):
                    axis = Quaternion(Z, palm + (digit - 1.5) * .28)
                    self.bone(layer, hand, hand + axis @ X * (.126 - .007 * digit), .013, p.BONE)
            for key, point in (("knee", knee), ("foot", foot), ("elbow", elbow), ("hand", hand)):
                joints[key + "_" + side] = socket(point, palm if key == "hand" else 0)
        return joints

    def skull(self, head, turn, t):
        for layer in GROUPS["head"]:
            self.volume(layer, head, (.136, .109, .147), p.BONE_SHADE, 4, turn)
            self.volume(layer, head + turn @ X * .096, (.06, .081, .124), p.BONE, 4, turn)
            if layer != "head_shaved":
                hair = head - turn @ X * .051 + Z * .043
                self.volume(layer, hair, (.113, .123, .134), p.LEATHER, 4, turn)
                if layer == "head_tail":
                    tip = hair + turn @ Vector((-.32, .111 * sin(tau * t - .49), -.044))
                    self.bone(layer, hair, tip, .053, p.LEATHER, 4)


def expose(root, selected):
    rig = json.loads(RIG.read_text())
    clips = {a["name"]: a for a in rig["animations"]}
    with (ROOT / "docs/art/clips.csv").open() as source:
        modes = {r[1]: r[3] for r in csv.reader(source) if r[2] == "ART-17"}
    if root == ROOT or ROOT in root.parents or (root / "content/rigs/sprinter.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    entries, hashes, index = [], {}, {}
    rig.update(frames="sheet.rigs.sprinter", clips=[])
    with tempfile.TemporaryDirectory() as work:
        camera = Camera(sum(GROUPS.values(), []), Path(work) / "sprinter.exr")
        actor = Sprinter(camera)
        for name in selected or clips:
            clip, mode = clips[name], modes[name]
            fps = 12 if name == "idle" else 24
            ticks = ceil(clip["seconds"] * fps)
            count = ticks + int(mode not in ("loop", "gait"))
            frames, sockets, shots = [{} for _ in range(count)], [], []
            stride = 2.8 if name == "chase" else clip.get("stride_m", 0)
            for i in range(count):
                sockets.append(actor.pose(name, clip["tracks"], i / ticks, stride))
                shots.append(camera.shoot())
            for key, layers in GROUPS.items():
                bounds = []
                for shot in shots:
                    mask = shot[key][0]
                    for layer in layers[1:]:
                        mask = Image.alpha_composite(mask, shot[layer][0])
                    bounds.append((mask,))
                for layer in layers:
                    cells, records = save(root, "sprinter", name, layer, [s[layer] for s in shots], bounds)
                    for frame, cell in zip(frames, cells, strict=True):
                        if frame.setdefault(key, cell) != cell:
                            raise ValueError(f"{name}: mismatched {layer} crop")
                    entries.extend(records)
            row = dict(name=name, mode=mode, seconds=clip["seconds"], fps=fps, stride_m=stride,
                       strike=clip.get("strike", 0), frames=frames, sockets=sockets)
            rig["clips"].append(row)
            hashes["content/rigs/sprinter.json#" + name] = hashlib.sha256(
                json.dumps(row, sort_keys=True).encode()).hexdigest()
            index[name] = sorted(GROUPS)
            print("Baked", name, count, flush=True)
    file = "assets/generated/rendered/sprinter/index.json"
    write(root / file, index)
    entries.append(dict(id=rig["frames"], path=file, type="other"))
    for entry in entries:
        entry.update(origin="generated", licence="project")
        hashes[entry["path"]] = hashlib.sha256((root / entry["path"]).read_bytes()).hexdigest()
    write(root / "assets/manifest/rendered_art_17.json", entries)
    write(root / "tools/artrender/hashes/art_17.json", hashes)
    write(root / "content/rigs/sprinter.json", rig)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("clips", nargs="*")
    args = parser.parse_args()
    expose(args.out.resolve(), args.clips)
