"""Line worker. Shift weight first, keep the left hand free to catch the ground."""

import sys
from math import atan2, cos, pi, sin, tau

import bpy  # Register mathutils before importing the model.
from mathutils import Quaternion, Vector

from artgen import palette as p
from camera import ROOT
from model import Sockets, X, Y, Z, bend, curve, socket
from proof import Player
from render import render


class Movement(Player):
    clips = {
        "start": ("once", .2, 0, 0),
        "stop": ("once", .3, 0, 0),
        "turn_fast": ("once", .25, 0, 0),
        "dodge": ("once", .45, 0, 0),
        "crouch": ("loop", 3, 0, 0),
    }

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        drive = brake = pivot = crouch = tuck = breath = step = roll = 0.0
        if clip == "start":
            drive = curve(t, (0, 0), (.6, 1), (1, .57))
            step = curve(t, (0, 0), (.28, 0), (1, 1))
        elif clip == "stop":
            brake = curve(t, (0, .35), (.26, 1), (.73, -.13), (1, 0))
            step = curve(t, (0, 1), (.35, .63), (.81, 0))
        elif clip == "turn_fast":
            pivot = curve(t, (0, 0), (.32, 1), (.68, .68), (1, 0))
            step = sin(pi * t)
        elif clip == "crouch":
            crouch, breath = 1, sin(tau * t)
        elif clip == "dodge":
            tuck = curve(t, (0, 0), (.28, 1), (.7, 1), (1, 0))
            roll = tau * curve(t, (0, 0), (.1, .025), (.91, .978), (1, 1))
        else:
            raise ValueError(clip)

        # Roll about the long diagonal from left shoulder to right hip.
        roll_axis = (Y - X * .32).normalized()
        spin = Quaternion(roll_axis, roll)
        mid = Z * .85
        twist = -.56 * pivot + .19 * step - .09 * crouch
        lean = .052 + .14 * drive - .105 * brake + .22 * crouch + .013 * breath + .29 * tuck
        hips = Vector((.054 * drive - .09 * brake - .11 * crouch, .053 * step + .05 * pivot,
                       .855 - .33 * crouch - .09 * (drive + brake + pivot) + .014 * breath))
        chest = hips + Vector((lean, -.042 * pivot + .021 * breath, .51 - .37 * abs(lean)))
        head = chest + Vector((.07 + .085 * crouch + .134 * tuck, .09 * pivot - .13 * tuck,
                               .24 - .074 * crouch - .18 * tuck))
        back = chest + Vector((-.21, 0, .09 * crouch))
        limbs = []
        for sign, side in ((1, "l"), (-1, "r")):
            knee_up = max(0, sin(pi * step)) * (.106 if sign < 0 else .024)
            foot = Vector((sign * (.15 + .195 * step + .05 * crouch) - .102 * pivot,
                           sign * (.115 + .08 * crouch + .15 * pivot), .075 + knee_up))
            foot = foot.lerp(hips + Vector((-.19, sign * .15, -.29 + sign * .07)), tuck)
            hip = hips + Y * sign * .115
            knee = bend(hip, foot, X + Y * sign * (.12 + crouch * .36 + .4 * tuck), .46)
            shoulder = chest + Quaternion(Z, twist) @ (Y * sign * .25)
            hand = shoulder + Vector((.26 - sign * .215 * step + .08 * drive + .09 * crouch,
                                      sign * (-.062 + .18 * brake + .136 * pivot),
                                      -.33 - (.27 if sign > 0 else -.035) * crouch))
            hand = hand.lerp(hips + Vector((.29, sign * .23, .04 + .14 * sign)), tuck)
            elbow = bend(shoulder, hand, Vector((-.55, sign * .65, -1)), .345)
            limbs.append((sign, side, hip, knee, foot, shoulder, elbow, hand))

        # Keep the lowest support on the ground through the inversion.
        drop = 0.0
        if clip == "dodge":
            supports = [(head, .19), (back, .26), (hips, .18), (chest, .21)]
            for _, _, _, knee, foot, shoulder, elbow, hand in limbs:
                supports.extend([(foot, .075), (knee, .11), (shoulder, .11), (elbow, .11), (hand, .07)])
            drop = min((spin @ (point - mid)).z + mid.z - radius for point, radius in supports)

        def place(pt: Vector) -> Vector:
            return spin @ (pt - mid) + mid - Z * drop

        draw = self.volume

        def rotated(layer: str, center: Vector, radii: tuple, colour: tuple, cell: int = 3,
                    rotation: Quaternion | None = None, **kwargs: object) -> None:
            draw(layer, place(center), radii, colour, cell, spin @ (rotation or Quaternion()), **kwargs)

        self.volume = rotated
        self.volume("legs", hips, (.16, .21, .13), p.DENIM)
        self.volume("body", chest - Z * .16, (.19, .26, .32), p.JACKET, 3,
                    Quaternion(Z, twist) @ Quaternion(Y, lean * 1.4), box=True)
        self.belt(hips)
        self.pack(back, step, drive * .12 - brake * .15 + tuck * .24, dt)
        self.helmet(head)
        joints = dict(torso=socket(place(chest), twist), back=socket(place(back)),
                      head=socket(place(head)), mouth=socket(place(head + X * .13 - Z * .065)))
        for sign, side, hip, knee, foot, shoulder, elbow, hand in limbs:
            self.bone("legs", hip, knee, .107, p.DENIM)
            self.bone("legs", knee, foot, .085, p.DENIM)
            boot = Quaternion(Z, pivot * -.85) @ Quaternion(Y, tuck * .72)
            self.volume("legs", foot + boot @ (X * .055), (.155, .078, .073), p.LEATHER, 3, boot, box=True)
            self.bone("body", back + Y * sign * .14, shoulder + Z * .06, .035, p.LEATHER)
            angle = atan2(hand.y - elbow.y, hand.x - elbow.x) * .32
            self.sleeve("body", p.JACKET, shoulder, elbow, hand, angle, sign)
            for key, pt in (("foot", foot), ("knee", knee), ("hand", hand), ("elbow", elbow)):
                axis = spin @ (Quaternion(Z, angle if key == "hand" else 0) @ X)
                joints[f"{key}_{side}"] = socket(place(pt), atan2(axis.y, axis.x))
        self.volume = draw
        return joints

    def belt(self, hips: Vector) -> None:
        self.volume("body", hips + Z * .049, (.175, .236, .048), p.LEATHER)
        for side in (-1, 1):
            pouch = hips + Vector((-.048, side * .222, .02))
            self.volume("body", pouch, (.09, .055, .102), p.LEATHER, box=True)
            self.volume("body", pouch + Z * .10, (.05, .025, .017), p.STEEL, 0, box=True)


if __name__ == "__main__":
    selected = sys.argv[1:] or list(Movement.clips)
    if set(selected) - Movement.clips.keys():
        raise SystemExit("Unknown movement")
    # Keep one manifest and hash ledger per rig index.
    render(ROOT, Movement, "player", "art_07", selected)
