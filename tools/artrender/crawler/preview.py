"""Render a prone Crawler in a separate checkout with the same keys as the puppet."""

import argparse
import json
from math import cos, radians, sin, tau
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


class Crawler(Worker):
    # Arms, head and trailing legs constantly cross. Keep depth testing within one exposure.
    layers = ["body"]
    clips = {}
    actions = {}

    def pose(self, name, t, dt):
        gait = "run" if name == "chase" else name
        joints = {tr["target"]: sample(tr["keys"], t) for tr in self.actions[gait]["tracks"]}
        if name == "chase":
            for track in self.actions[name]["tracks"]:
                joints[track["target"]] += sample(track["keys"], t)

        def joint(key):
            x, y, angle = joints.get(key, (0, 0, 0))
            return Vector((x, -y, 0)), Quaternion(Z, -radians(angle))

        shift, twist = joint("body")
        lift = .027 * cos(tau * (2 * t - .4)) if gait in ("walk", "run") else 0
        chest_delta, turn = joint("torso")
        turn = twist @ turn
        hips = shift + twist @ Vector((-.227, 0, .144))
        chest = shift + twist @ (Vector((.075, 0, .19 + lift)) + chest_delta)
        neck, yaw = joint("head")
        face = twist @ yaw
        head = shift + twist @ (neck + Vector((.313, 0, .25 + lift)))
        visible = name != "hidden" and (name != "grab" or t > .28)
        if visible:
            self.bone("body", hips, chest, .143, p.CLOTH_BROWN)
            self.volume("body", chest, (.216, .254, .128), p.CLOTH_BROWN, 3, turn)
            self.volume("body", chest + turn @ Vector((-.082, -.077, .105)),
                        (.126, .07, .034), p.RUST, 3, turn)
            for i in range(4):
                rib = chest + turn @ Vector((-.085 + i * .048, .11, .103))
                self.bone("body", rib, rib + turn @ Vector((.032, .077, -.037)), .014, p.LINEN)
            self.volume("body", head, (.16, .129, .133), p.BONE_SHADE, 4, face)
            self.volume("body", head - face @ X * .073 + Z * .055,
                        (.109, .132, .091), p.LEATHER, 4, face)
            self.volume("body", head + face @ X * .13, (.072, .077, .082), p.BLOOD_DARK, 4)
            for side in (-1, 1):
                eye = head + face @ Vector((.083, .072 * side, .091))
                self.volume("body", eye, (.046, .034, .024), p.INK, 4)
        lower = "legs" if name == "sleep" else "body"
        sockets = dict(torso=socket(chest), mouth=socket(head + face @ X * .199),
                       head=socket(head, face.to_euler().z), back=socket(hips))
        for side, sign in (("l", 1), ("r", -1)):
            hip = hips + twist @ Y * .083 * sign
            d, rot = joint("leg_" + side)
            if "leg_" + side not in joints:
                rot = Quaternion(Z, radians(169 * sign))
            foot = hip + twist @ (d + rot @ X * .69)
            foot.z = .068
            knee = bend(hip, foot, Y * sign, .36)
            knee.z = .094
            shoulder = chest + turn @ Y * sign * .207
            offset, hook = joint("hand_" + side)
            hand = chest + turn @ Vector((.46, .24 * sign, 0)) + twist @ offset
            hand.z = .057 + .057 * max(0, sin(tau * t) * sign) if gait in ("run", "walk") else .057
            elbow = bend(shoulder, hand, Y * sign - .3 * X, .299)
            if visible:
                self.bone(lower, hip, knee, .086, p.DENIM)
                calf = p.BONE_SHADE if sign < 0 else p.DENIM
                self.bone(lower, knee, foot, .058, calf)
                self.volume(lower, foot, (.105, .062, .067), p.LEATHER, 3, twist @ rot)
                self.bone("body", shoulder, elbow, .088, p.CLOTH_BROWN)
                self.bone("body", elbow, hand, .061, p.BONE_SHADE)
                self.volume("body", hand, (.076, .071, .044), p.BONE_SHADE, 4, hook)
            for digit in range(4):
                spread = digit - 1.5
                direction = turn @ hook @ Quaternion(Z, spread * .271)
                start = hand + direction @ Vector((.038, .019 * spread, 0))
                middle = start + direction @ X * (.117 - abs(spread) * .026)
                tip = middle + direction @ Vector((.053, -.019 * sign, -.022))
                self.bone("body", start, middle, .019, p.BONE, 4)
                self.bone("body", middle, tip, .015, p.RUST, 4)
            for key, point in (("hand", hand), ("elbow", elbow), ("foot", foot), ("knee", knee)):
                sockets[key + "_" + side] = socket(point)
        return sockets


def bake(root, selected):
    if root == ROOT or ROOT in root.parents or (root / "content/rigs/crawler.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    rig = json.loads(RIG.read_text())
    Crawler.actions = {a["name"]: a for a in rig["animations"]}
    for name, (mode, seconds) in timing().items():
        action = Crawler.actions[name]
        stride = Crawler.actions["run"]["stride_m"] if name == "chase" else action.get("stride_m", 0)
        Crawler.clips[name] = (mode, seconds, stride, action.get("strike", 0))
    write(root / "content/rigs/crawler.json", rig)
    keys = selected or list(Crawler.clips)
    # The five-second sleep exceeds the atlas height as one unbroken layer.
    if "sleep" in keys:
        Crawler.layers = ["body", "legs"]
        render(root, Crawler, "crawler", "art_18", ["sleep"])
    rest = [key for key in keys if key != "sleep"]
    if rest:
        Crawler.layers = ["body"]
        render(root, Crawler, "crawler", "art_18", rest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("clips", nargs="*")
    args = parser.parse_args()
    bake(args.out.resolve(), args.clips)
