"""Render fighters on one skeleton for the separate desktop review."""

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


COATS = dict(trooper=(p.rgb("4c5866"), p.REFLECTOR), scavenger=(p.rgb("5e4438"), p.HAZARD),
             gunman=(p.rgb("555a42"), p.HELMET), ferryman=(p.rgb("4b5148"), p.rgb("80aaa7")),
             acolyte=(p.rgb("4d4a48"), p.BONE))


class Fighter(Worker):
    actions = {}
    clips = {}
    layers = ["body"]

    def cap(self, centre, face, cloth, stripe):
        def hat(x, y, z, dims, colour, box=False):
            self.volume("body", centre + face @ Vector((x, y, z)), dims, colour,
                        3, face, box=box)

        hat(0, 0, 0, (.124, .112, .146), p.SKIN)
        hat(.12, 0, -.024, (.04, .038, .046), p.SKIN)
        hat(-.035, 0, .062, (.121, .119, .108), p.LEATHER)
        if self.woman:
            hat(-.16, .046, .078, (.08, .069, .084), p.JACKET_DARK)
            hat(-.174, .042, .121, (.024, .053, .048), stripe)
        if self.look == "trooper":
            hat(-.004, 0, .099, (.163, .155, .13), cloth)
            hat(.122, 0, .071, (.066, .123, .032), p.RUBBER, True)
            hat(-.096, 0, .18, (.02, .113, .026), stripe, True)
        elif self.look == "acolyte":
            hat(-.088, 0, .092, (.212, .149, .126), cloth)
            hat(-.23, .019, .096, (.135, .078, .066), cloth)
            hat(.064, 0, .124, (.027, .123, .05), stripe)
        elif self.look == "gunman":
            hat(-.023, 0, .109, (.14, .13, .093), cloth)
            hat(.143, 0, .132, (.1, .104, .022), stripe)
        else:
            hat(-.02, 0, .101, (.141, .122, .078), stripe)
            if self.look == "ferryman":
                hat(0, 0, .104, (.202, .187, .029), cloth)

    def pose(self, name, t, dt):
        joints = {tr["target"]: sample(tr["keys"], t) for tr in self.actions[name]["tracks"]}
        cloth, stripe = COATS[self.look]
        stride = self.clips[name][2]
        crouch = name.startswith("crouch") or name.startswith("sit") or name in ("cover_in", "tend", "cower", "pray", "wounded")
        fallen = name in ("dead", "dead_back", "knocked_down")
        fall = curve(t, (0, 0), (.22, .02), (.85, 1)) if fallen else int(name == "sleep")
        if name == "rise":
            fall = 1 - curve(t, (0, 0), (.18, .07), (.74, 1))
        dx, dy, yaw = joints.get("torso", (0, 0, 0))
        turn = Quaternion(Z, -radians(yaw))
        width = .222 if self.woman else .253
        height = (.79 if self.woman else .86) - .24 * crouch
        hip = Vector((0, -.025 * sin(tau*t) if stride else 0,
                      (height - (.045 * cos(2*tau*t) if stride else 0)) * (1-fall) + .13 * fall))
        chest = hip + Vector((dx + .043 + .08*crouch, -dy, .47 * (1-fall) + .051))
        back = chest - turn @ X * .149
        self.bone("body", hip, chest, .155, cloth)
        self.volume("body", chest, (.153, width, .188), cloth, 4, turn)
        self.volume("body", back, (.104, width*.76, .152), cloth, 4, turn, box=True)
        for side in (-1, 1):
            self.bone("body", back + turn @ Y*side*.108 + Z*.117,
                      chest + turn @ Y*side*(width-.03) + Z*.143, .024, stripe)
        hx, hy, angle = joints.get("head", (0, 0, 0))
        head = chest + Vector((.064 + hx - dx, dy - hy, .247 * (1 - fall)))
        face = Quaternion(Z, -radians(angle))
        self.cap(head, face, cloth, stripe)
        result = dict(torso=socket(chest, -radians(yaw)), back=socket(back),
                      head=socket(head, -radians(angle)), mouth=socket(head + face @ X*.155))
        for side, sign in (("l", 1), ("r", -1)):
            phase = (t + (.5 if sign < 0 else 0)) % 1
            lx, ly, ankle = joints.get("leg_" + side, (0, 0, 0))
            rise = 0
            if stride:
                # The sole leaves the ground as soon as the heel starts to return.
                span = dict(patrol=15, walk=14, run=9, flee=8, crouch_walk=14, climb=14, carry=14, push=14)[name]
                contact = (span - (sign < 0)) / 32
                swing = max(0, phase - contact) / (1 - contact)
                lx = stride * (contact/2 - phase + curve(swing, (0, 0), (1, 1)))
                rise = .166 * sin(pi * swing)
            foot = Vector((lx - .06, sign*.115 - ly, .075 + rise))
            knee = bend(hip + Y*sign*.105, foot, X + Y*sign*.37, .447)
            self.bone("body", hip + Y*sign*.105, knee, .102, p.DENIM)
            self.bone("body", knee, foot, .082, p.DENIM)
            self.volume("body", foot + X*.041, (.15, .076, .071), p.LEATHER, box=True,
                        rotation=Quaternion(Z, -radians(ankle)))
            shoulder = chest + turn @ Y * sign * width
            fx, fy, tilt = joints.get("hand_" + side, (0, 0, 0))
            hand = chest + turn @ Vector((.32, sign*.17, -.21)) + Vector((fx, -fy, .21*fall))
            elbow = bend(shoulder, hand, Vector((-.55, sign*.58, -.64)), .335)
            self.bone("body", shoulder, elbow, .103, cloth)
            self.bone("body", shoulder.lerp(elbow, .32), shoulder.lerp(elbow, .57), .106, stripe)
            self.bone("body", elbow, hand, .08, cloth)
            self.volume("body", hand, (.09, .069, .056), p.SKIN, 4, turn)
            result["hand_"+side] = socket(hand, -radians(yaw+tilt))
            for key, point in (("foot", foot), ("elbow", elbow), ("knee", knee)):
                result[key + "_" + side] = socket(point)
        return result


def bake(root, selected, look, woman, residents=False):
    if root == ROOT or ROOT in root.parents or (root / "content/rigs/human.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    rig = json.loads(RIG.read_text())
    Fighter.actions = {a["name"]: a for a in rig["animations"]}
    Fighter.look, Fighter.woman = look, woman
    from residents import timing as occupations
    for name, (mode, seconds) in (occupations() if residents else timing()).items():
        action = Fighter.actions[name]
        Fighter.clips[name] = (mode, seconds, action.get("stride_m", 0), action.get("strike", 0))
    write(root / "content/rigs/human.json", rig)
    render(root, Fighter, "human", "art_23" if residents else "art_21", selected or list(Fighter.clips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("clips", nargs="*")
    parser.add_argument("--look", choices=COATS, default="trooper")
    parser.add_argument("--woman", action="store_true")
    parser.add_argument("--residents", action="store_true")
    args = parser.parse_args()
    bake(args.out.resolve(), args.clips, args.look, args.woman, args.residents)
