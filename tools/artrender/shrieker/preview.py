"""Render the Shrieker for the separate desktop review."""

import argparse
import json
from math import cos, pi, radians, sin, tau
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

from artgen import palette as p
from model import Worker, X, Y, Z, bend, curve, socket
from render import render, write
from tracks import ROOT, RIG, timing


def sample(track, t):
    for a, b in zip(track, track[1:]):
        if t <= b[0]:
            f = curve(t, (a[0], 0), (b[0], 1))
            return Vector(a[1:]).lerp(Vector(b[1:]), f)
    return Vector(track[-1][1:])


class Shrieker(Worker):
    actions = {}
    clips = {}

    def pose(self, name, t, dt):
        gait = "run" if name == "chase" else name
        at = {tr["target"]: sample(tr["keys"], t) for tr in self.actions[gait]["tracks"]}
        if name == "chase":
            at["head"] += sample(self.actions[name]["tracks"][0]["keys"], t)
        stride = self.clips[name][2]
        inhale = t / .6 if name == "special" else t if name == "breath" else 0
        fan = curve(inhale, (0, 0), (.21, .24), (.83, 1), (1, .95), (1.45, .05), (1.67, 0))
        prone = 1 if name == "crawl" else 0
        if name.startswith("dead") or name == "knocked_down":
            prone = curve(t, (0, 0), (.23, .06), (.78, 1), (.87, .92), (1, 1))
        if name == "rise":
            prone = curve(t, (0, 1), (.29, .87), (.83, 0))
        reverse = -1 if name in ("dead_back", "dead_blast", "knocked_down", "rise") else 1
        dx, dy, yaw = at.get("torso", (0, 0, 0))
        turn = Quaternion(Z, -radians(yaw))
        bob = -.053 * sin(2 * tau * t) if stride else 0
        hips = Vector((0, 0, (.78 + bob) * (1 - prone) + .123 * prone))
        chest = hips + Vector((dx + .081, -dy, .419 + .12 * fan)).lerp(.42 * reverse * X, prone)
        hx, hy, angle = at.get("head", (0, 0, 0))
        neck = Vector((.192 + hx - dx, -.75 * hy, .158 + .056 * fan))
        head = chest + neck.lerp(reverse * X * .32, prone)
        face = Quaternion(Z, -radians(angle))
        self.bone("body", hips, chest, .143, p.CLOTH_GREEN)
        self.volume("body", chest, (.153, .193 + .059 * fan, .156), p.BRUISE, 3, turn)
        self.volume("head", head, (.136, .122, .138), p.BONE_SHADE, 4, face)
        self.volume("head", head - face @ X * .071 + Z * .031, (.106, .118, .132),
                    p.CLOTH_BROWN, 3, face)
        mouth = head + face @ X * (.123 + fan * .032)
        self.volume("head", mouth, (.041 + .054 * fan, .08, .078), p.BLOOD_DARK, 4, face)
        sockets = dict(head=socket(head, -radians(angle)), mouth=socket(mouth),
                       torso=socket(chest, -radians(yaw)), back=socket(chest - turn @ X * .12))
        for side, sign in (("l", 1), ("r", -1)):
            phase = (t + (.5 if sign < 0 else 0)) % 1
            hip = hips + Y * sign * .09
            if stride and not prone:
                interval = (.19 if gait == "run" else .45) - (.031 if sign < 0 else 0)
                reach = stride * (interval * .5 - phase + curve(phase, (interval, 0), (1, 1)))
                lift = sin(pi * max(0, phase - interval) / (1 - interval))
                foot = Vector((reach, .103 * sign, .072 + (.32 if gait == "run" else .134) * lift))
            else:
                x, y, _ = at.get("leg_" + side, (0, 0, 0))
                foot = Vector((x - .054, sign * .118 - y, .072))
                foot = foot.lerp(Vector((-.713 * reverse, .176 * sign, .068)), prone)
            knee = bend(hip, foot, X + Y * sign * (.13 + prone), .434)
            self.bone("legs", hip, knee, .094, p.DENIM)
            self.bone("legs", knee, foot, .068, p.DENIM if sign > 0 else p.BONE_SHADE)
            self.volume("legs", foot, (.128, .069, .066), p.LEATHER, 3, box=True)
            shoulder = chest + turn @ Y * .183 * sign
            x, y, _ = at.get("hand_" + side, (0, 0, 0))
            height = -.19 + .186 * fan
            if gait == "climb":
                height = .37 * cos(tau * t) * sign
            hand = shoulder + Vector((.294 + x, .047 * sign - y, max(.067 - shoulder.z, height)))
            elbow = bend(shoulder, hand, Vector((-.58, .63 * sign, -.74)), .32)
            self.bone("body", shoulder, elbow, .073, p.BRUISE)
            self.bone("body", elbow, hand, .061, p.BONE_SHADE)
            self.volume("body", hand, (.075, .067, .055), p.BONE, 4)
            for i in range(4):
                direction = Quaternion(Z, (i - 1.5) * .32 + .85 * sign * fan)
                self.bone("body", hand, hand + direction @ X * (.132 - .008 * i), .012, p.BONE)
            for i in range(5):
                amount = fan * (1 - i * .052)
                base = chest + turn @ Vector((.106 - i * .053, sign * .084, .128))
                joint = base + turn @ Vector((-.027, sign * (.101 + .103 * amount), .012))
                end = joint + turn @ Vector(((2 - i) * .105 * amount - .047,
                                               sign * (.027 + .265 * amount), .047 * fan))
                self.bone("body", base, joint, .023, p.BLOOD_DARK, 4)
                self.bone("body", joint, end, .019, p.BONE, 4)
            for key, point in (("hand", hand), ("foot", foot), ("elbow", elbow), ("knee", knee)):
                sockets[key + "_" + side] = socket(point)
        return sockets


def bake(root, selected):
    if root == ROOT or ROOT in root.parents or (root / "content/rigs/shrieker.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    rig = json.loads(RIG.read_text())
    Shrieker.actions = {a["name"]: a for a in rig["animations"]}
    for name, (mode, seconds) in timing().items():
        action = Shrieker.actions[name]
        gait = Shrieker.actions["run"] if name == "chase" else action
        Shrieker.clips[name] = (mode, seconds, gait.get("stride_m", 0), action.get("strike", 0))
    write(root / "content/rigs/shrieker.json", rig)
    render(root, Shrieker, "shrieker", "art_19", selected or list(Shrieker.clips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("clips", nargs="*")
    args = parser.parse_args()
    bake(args.out.resolve(), args.clips)
