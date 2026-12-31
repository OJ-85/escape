"""Roof course poses. The motor owns translation and the ground shadow."""

import sys
from math import atan2, cos, pi, sin, tau

import bpy
from mathutils import Quaternion, Vector

from artgen import palette as p
from camera import ROOT
from fallback import update
from model import Sockets, X, Y, Z, bend, curve, socket
from movement import Movement
from render import render


def reach(start: Vector, target: Vector, limit: float) -> Vector:
    delta = target - start
    return target if delta.length <= limit else start + delta.normalized() * limit


class Traversal(Movement):
    clips = {
        "vault": ("once", .45, 0, 0),
        "jump": ("once", .5, 0, 0),
        "climb": ("gait", .8, .96, 0),
        "mantle": ("once", .6, 0, 0),
        "grapple": ("once", .8, 0, 0),
    }

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        ladder = clip == "climb"
        # Wind up, pass over the ledge, compress at contact.
        beat = curve(t, (0, 0), (.17, .24), (.46, 1), (.79, .58), (1, 0))
        dip = curve(t, (0, 0), (.14, 1), (.39, 0), (.74, 0), (.93, 1), (1, .52))
        sway = sin(tau * t)
        swing = sin(pi * t)
        if ladder:
            lean, twist = .133 + .028 * cos(2 * tau * t), .24 * sway
            hips = Vector((-.09, .055 * sway, .76 + .022 * cos(2 * tau * t)))
        else:
            lean = .085 + .12 * dip + {"vault": .19, "jump": .165,
                     "mantle": .3, "grapple": -.32}[clip] * beat
            twist = {"vault": .78, "jump": -.35, "mantle": .25, "grapple": -.43}[clip] * beat
            hips = Vector((-.054 * dip, -.084 * twist, .845 - .18 * dip))
        turn = Quaternion(Z, twist)
        chest = hips + Vector((lean, .035 * twist, .51 - .39 * abs(lean)))
        head = chest + Vector((.054 + .41 * lean, .02 * twist, .23 - .09 * abs(lean)))
        back = chest + turn @ (-X * .208) + Z * (.22 * lean)
        joints = dict(torso=socket(chest, twist), back=socket(back, twist),
                      head=socket(head), mouth=socket(head + X * .13 - Z * .065))
        self.volume("legs", hips, (.16, .21, .13), p.DENIM, 3, Quaternion(Z, -.51 * twist))
        self.belt(hips)
        self.volume("body", chest - Z * .16, (.19, .26, .32), p.JACKET, 3,
                    turn @ Quaternion(Y, lean * 1.65), box=True)
        self.helmet(head)
        self.pack(back, twist, .4 * lean, dt)
        for sign, side in ((1, "l"), (-1, "r")):
            hip = hips + Quaternion(Z, -.51 * twist) @ (Y * sign * .115)
            shoulder = chest + turn @ (Y * sign * .246)
            foot = Vector((sign * .14, sign * .14, .075))
            hand = shoulder + Vector((.23, .037 * sign, -.39))
            if ladder:
                # The planted sole travels back one rung while the other knee lifts.
                phase = (t + (.5 if sign < 0 else 0)) % 1
                lift = max(0, -sin(tau * phase))
                along = .24 - .96 * phase if phase < .5 else -.24 + .96 * (phase - .5)
                foot = Vector((along, .155 * sign, .12 + .31 * lift))
                hand = shoulder + Vector((.33 + .135 * sign * sway, sign * .06,
                                          .19 + .312 * sign * cos(tau * t)))
            elif clip == "jump":
                foot += Vector((.48 * swing * sign, .075 * sign * beat,
                                beat * (.22 if sign > 0 else .44)))
                hand += Vector((-.55 * sign * beat, sign * .225 * beat, .25 * beat))
            elif clip == "vault":
                # Both boots pass to the right of a single planted palm.
                foot += Vector((-.52 * sway, -.47 * beat, (.42 + .12 * sign) * beat))
                if sign > 0:
                    palm = Vector((.14 + .97 * sway, .45, .8))
                    hand = hand.lerp(palm, min(1, swing * 1.55))
                else:
                    hand += Vector((-.59 * beat, -.19 * beat, .43 * beat))
            elif clip == "mantle":
                foot += Vector((-.31 * beat + .23 * sign * swing, sign * .23 * beat,
                                (.51 if sign > 0 else .12) * beat))
                ledge = Vector((.36 + .42 * cos(pi * t), .285 * sign, 1.46 - .72 * t))
                hand = hand.lerp(ledge, min(1, 2.45 * swing))
            elif clip == "grapple":
                # Reach for the line, hang back, then swing both feet forward.
                pull = curve(t, (0, 0), (.2, 1), (.59, .87), (.92, 0))
                grip = chest + Vector((.39 + .06 * sign, -.065, .42 - .085 * sign))
                hand = hand.lerp(grip, pull)
                foot += Vector((-.415 * sway + .25 * beat, .126 * sign * beat, .33 * beat))
            foot = reach(hip, foot, .916)
            hand = reach(shoulder, hand, .687)
            knee = bend(hip, foot, X + Y * (.39 * sign), .46)
            elbow = bend(shoulder, hand, Vector((-.65, sign, -.82)), .345)
            boot = Quaternion(Z, sign * .125 - twist * .63)
            self.bone("legs", hip, knee, .107, p.DENIM)
            self.bone("legs", knee, foot, .085, p.DENIM)
            self.volume("legs", foot + boot @ (X * .055), (.155, .078, .073),
                        p.LEATHER, 3, boot, box=True)
            self.bone("body", back + Y * sign * .14, shoulder + Z * .06, .035, p.LEATHER)
            angle = atan2(hand.y - elbow.y, hand.x - elbow.x) * .35
            self.sleeve("body", p.JACKET, shoulder, elbow, hand, angle, sign)
            joints["foot_" + side] = socket(foot, sign * .125 - twist * .63)
            joints["knee_" + side] = socket(knee)
            joints["hand_" + side] = socket(hand, angle)
            joints["elbow_" + side] = socket(elbow)
        return joints


if __name__ == "__main__":
    selected = sys.argv[1:] or list(Traversal.clips)
    if set(selected) - Traversal.clips.keys():
        raise SystemExit("Unknown traversal clip")
    render(ROOT, Traversal, "player", "art_07", selected)
    update(ROOT / "content/rigs/player.json")
