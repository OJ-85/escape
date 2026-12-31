"""Model the Mother and her nest for the separate review project."""

import argparse
import json
from math import pi, radians, sin, tau
from pathlib import Path
from unittest.mock import patch

import bpy
from mathutils import Quaternion, Vector
from PIL import Image

import atlas
import camera
from artgen import palette as p
from model import Worker, X, Y, Z, bend, curve, socket
from render import render, write
from tracks import ROOT, RIG, timing

CELL = atlas.pack
SIDE = 512
LIMIT = 4096


def wide(shots, alternate=None):
    """Reuse the original crop, pivot and mip gutter in a wider shelf for this boss."""
    cells = [CELL([shot]) for shot in shots]
    frames = [poses[0] for poses, _ in cells]
    rows = []
    width = height = 0
    for i in sorted(range(len(cells)), key=lambda n: -cells[n][1][0].height):
        w, h = cells[i][1][0].size
        row = next((r for r in rows if r[0] + w <= LIMIT), None)
        if row is None:
            row = [0, height]
            rows.append(row)
            height += h
        frames[i][0] += row[0]
        frames[i][1] += row[1]
        row[0] += w
        width = max(width, row[0])
    if height > LIMIT:
        raise ValueError(f"Oversize sheet {width} x {height}")
    sheets = []
    for channel, (_, mode, fill) in enumerate(atlas.CHANNELS):
        sheet = Image.new(mode, (width, height), fill)
        for frame, (_, tile) in zip(frames, cells, strict=True):
            sheet.paste(tile[channel], (frame[0] - atlas.GUTTER, frame[1] - atlas.GUTTER))
        sheets.append(sheet)
    return frames, sheets


def sample(track, t):
    for a, b in zip(track, track[1:]):
        if t <= b[0]:
            f = curve(t, (a[0], 0), (b[0], 1))
            return Vector(a[1:]).lerp(Vector(b[1:]), f)
    return Vector(track[-1][1:])


class Mother(Worker):
    layers = ["body"]
    clips = {}
    actions = {}

    def ball(self, at, size, colour, wet=28, turn=None):
        self.volume("body", at, size, colour, 4, turn, shine=wet)

    def link(self, a, b, radius, colour):
        self.bone("body", a, b, radius, colour, 4)

    def nest(self, centre, turn, t, exposed):
        self.ball(centre, (.72, .78, .36), p.LEATHER, 85, turn)
        # Three small faces with sunken eyes are sunk into the bony shell.
        for i, (x, y, radius) in enumerate([(-.42, .27, .226), (-.18, -.4, .21),
                                            (.019, .125, .243), (.18, .51, .16), (-.55, -.17, .15)]):
            at = centre + turn @ Vector((x, y, .273))
            r = radius * (1 + .038 * sin(tau * t + i))
            self.ball(at, (r, .94*r, r), p.LINEN, 115)
            self.ball(at + Z * r * .26, (.86*r, .79*r, .78*r), p.BONE_SHADE, 91)
            if i < 3:
                yaw = turn @ Quaternion(Z, .47 - .68 * i)
                for side in (-1, 1):
                    eye = at + yaw @ Vector((.018, side * .061, r * .97))
                    self.ball(eye, (.037, .033, .02), p.INK)
                self.ball(at + yaw @ Vector((.104, 0, r * .84)), (.047, .052, .023), p.BLOOD_DARK)
            self.ball(at + Vector((-.078, -.051, r * .95)), (.027, .048, .014), p.BONE, 179)
        for side in (-1, 1):
            for i in range(4):
                base = centre + turn @ Vector((.181 + .125*i, side*.092, .43))
                tip = base + turn @ Vector((-.21, side*(.49 + exposed*.224), -.093))
                self.link(base, tip, .047, p.BONE)
            for i in range(2):
                start = centre + turn @ Vector((-.36, side*(.19 + i*.27), .014))
                end = start + Vector((-.593 + .12*i, .147*sin(tau*t + i + side), -.126))
                self.link(start, end, .047, p.BLOOD_DARK)

    def pose(self, name, t, dt):
        gait = "run" if name == "chase" else name
        joints = {tr["target"]: sample(tr["keys"], t) for tr in self.actions[gait]["tracks"]}
        if name == "chase":
            joints["head"] += sample(self.actions[name]["tracks"][0]["keys"], t)
        stride = self.clips[name][2]
        death = name.startswith("dead") or name in ("knocked_down", "death_scene")
        collapse = curve(t, (0, 0), (.23, .03), (.77, 1)) if death else 0
        if name == "rise":
            collapse = 1 - curve(t, (0, 0), (.25, .17), (.87, 1))
        exposed = float(name in ("dazed", "split", "tear_wiring")) + collapse
        dx, dy, angle = joints.get("torso", (0, 0, 0))
        turn = Quaternion(Z, -radians(angle))
        z = .96 - .66 * collapse + (.068 * sin(tau * 2 * t) if stride else 0)
        torso = Vector((dx - .06, -dy, z))
        centre = torso - turn @ X * .26
        self.nest(centre, turn, t, min(1, exposed))
        hx, hy, yaw = joints.get("head", (0, 0, 0))
        head = Vector((.533 + hx, -hy, z + .302))
        face = Quaternion(Z, -radians(yaw))
        self.ball(head, (.314, .34, .244), p.BONE_SHADE, 61, face)
        mouth = head + face @ X * .208 + Z * .106
        self.ball(mouth, (.176, .152, .106), p.BLOOD_DARK, 115, face)
        result = dict(head=socket(head, -radians(yaw)), mouth=socket(mouth),
                      torso=socket(torso, -radians(angle)), back=socket(centre))
        for side, sign in (("l", 1), ("r", -1)):
            for i in range(3):
                tooth = mouth + face @ Vector((-.093 + i*.093, sign*.108, .08))
                self.link(tooth, tooth - face @ Y * sign * .085, .021, p.BONE)
            phase = (t + (.5 if sign < 0 else 0)) % 1
            if stride:
                hold = (.416 if gait == "walk" else .23) - (.025 if sign < 0 else 0)
                reach = stride * (hold*.5 - phase + curve(phase, (hold, 0), (1, 1)))
                lift = sin(pi * max(0, phase - hold) / (1 - hold))
                foot = Vector((reach - .21, sign*.374, .119 + .29*lift))
            else:
                x, y, _ = joints.get("leg_" + side, (0, 0, 0))
                foot = Vector((x - .423, sign*.412 - y, .119))
            hip = torso + turn @ Vector((-.34, sign*.365, -.057))
            knee = bend(hip, foot, -X + Y * sign, .58)
            self.link(hip, knee, .191, p.CLOTH_BROWN)
            self.link(knee, foot, .141, p.LEATHER)
            self.ball(foot, (.231, .135, .12), p.BLOOD_DARK)
            shoulder = torso + turn @ Vector((.22, sign*.68, .148))
            fx, fy, _ = joints.get("hand_" + side, (0, 0, 0))
            hand = torso + turn @ Vector((.98, sign*.5, -.11)) + Vector((fx, -fy, 0))
            elbow = bend(shoulder, hand, Vector((-.38, sign, -.68)), .548)
            self.link(shoulder, elbow, .188, p.BONE_SHADE)
            self.link(elbow, hand, .133, p.BRUISE)
            self.ball(hand, (.146, .161, .112), p.LEATHER, 109)
            for i in range(4):
                end = hand + Vector((.24 - .021 * i, .107 * (i - 1.5), -.037))
                self.link(hand, end, .04, p.BONE)
            for key, point in (("hand", hand), ("foot", foot), ("elbow", elbow), ("knee", knee)):
                result[key + "_" + side] = socket(point)
        return result


def bake(root, selected):
    if root == ROOT or ROOT in root.parents or (root / "content/rigs/den_mother.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    rig = json.loads(RIG.read_text())
    Mother.actions = {a["name"]: a for a in rig["animations"]}
    for name, (mode, seconds) in timing().items():
        action = Mother.actions[name]
        gait = Mother.actions["run"] if name == "chase" else action
        Mother.clips[name] = (mode, seconds, gait.get("stride_m", 0), action.get("strike", 0))
    write(root / "content/rigs/den_mother.json", rig)
    with patch.object(camera, "SIDE", SIDE), patch.object(atlas, "SIDE", SIDE), patch.object(atlas, "pack", wide):
        render(root, Mother, "den_mother", "art_20", selected or list(Mother.clips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("clips", nargs="*")
    args = parser.parse_args()
    bake(args.out.resolve(), args.clips)
