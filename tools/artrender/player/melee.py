"""Line worker. Brace with the rear boot and lead the swing from the waist."""

import sys
from math import cos, sin, tau

import bpy
from mathutils import Quaternion, Vector

from artgen import palette as p
from camera import ROOT
from model import Sockets, X, Y, Z, bend, curve, socket
from movement import Movement
from render import render


class Melee(Movement):
    clips = {
        "guard": ("loop", 1.2, 0, 0),
        "attack_heavy": ("strike", .8, 0, .54),
        "shove": ("strike", .4, 0, .42),
    }

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        shove = clip == "shove"
        guard = clip == "guard"
        beat = self.clips[clip][-1]
        breath = sin(tau * t) if guard else 0
        load = .18 if shove else .35
        drive = 0 if guard else curve(t, (0, 0), (load, -.28), (beat, 1),
                                       (.72, .46), (.93, -.045), (1, 0))
        swing = 0 if guard or shove else curve(t, (0, 0), (load, -1), (beat, .12),
                                                (.66, .96), (.86, .28), (1, 0))
        hips_turn = 0 if guard or shove else curve(t, (0, 0), (.23, -.42), (.48, .29),
                                                    (.63, .49), (.88, -.045), (1, 0))
        twist = -.23 + .035 * breath if guard else hips_turn + .41 * swing
        hips = Vector((.088 * drive, -.048 * hips_turn, .82 - .05 * abs(drive)))
        chest = hips + Vector((.093 + .09 * drive, .013 * breath, .47 + .018 * breath))
        head = chest + Vector((.073 + .038 * drive, .05 * swing, .23))
        back = chest + Quaternion(Z, twist) @ (-X * .21)
        joints = dict(torso=socket(chest, twist), back=socket(back, twist),
                      head=socket(head), mouth=socket(head + X * .13 - Z * .065))
        self.volume("legs", hips, (.16, .21, .13), p.DENIM, 3, Quaternion(Z, hips_turn))
        self.belt(hips)
        self.volume("body", chest - Z * .16, (.19, .26, .32), p.JACKET, 3,
                    Quaternion(Z, twist), box=True)
        self.helmet(head)
        self.pack(back, swing, .16 * drive, dt)
        for sign, side in ((1, "l"), (-1, "r")):
            # Heels swivel under load, the contact points stay fixed.
            foot = Vector((.217 * sign, .144 * sign, .075))
            hip = hips + Quaternion(Z, hips_turn) @ (Y * sign * .115)
            knee = bend(hip, foot, X + Y * (.24 * sign + .52 * hips_turn), .46)
            self.bone("legs", hip, knee, .107, p.DENIM)
            self.bone("legs", knee, foot, .085, p.DENIM)
            toe = .16 * sign + hips_turn * (.36 if sign > 0 else .89)
            boot = Quaternion(Z, toe)
            self.volume("legs", foot + boot @ (X * .055), (.155, .078, .073), p.LEATHER, 3, boot, box=True)
            joints["foot_" + side] = socket(foot, toe)
            joints["knee_" + side] = socket(knee)
            shoulder = chest + Quaternion(Z, twist) @ (Y * sign * .25)
            self.bone("body", back + Y * sign * .14, shoulder + Z * .06, .035, p.LEATHER)
            if guard:
                angle = .76 + .05 * cos(tau * t)
                hand = chest + Vector((.34 + .018 * breath + sign * .05, sign * .168,
                                       -.034 if sign < 0 else .061))
            elif shove:
                angle = .14 * sign
                hand = shoulder + Vector((.235 + .413 * drive, -.064 * sign, -.15 + .106 * drive))
            else:
                # The off hand grips the same shaft behind the driving fist.
                angle = 1.47 * swing
                grip = chest + Vector((.31 + .258 * drive - .293 * abs(swing),
                                       -.071 + .36 * swing, -.17 + .105 * drive - .16 * min(0, swing)))
                hand = grip if sign < 0 else grip - Quaternion(Z, angle) @ (X * .15) + Y * .05
            elbow = bend(shoulder, hand, Vector((-.55, sign * .71, -1)), .345)
            self.sleeve("body", p.JACKET, shoulder, elbow, hand, angle, sign)
            joints["hand_" + side] = socket(hand, angle)
            joints["elbow_" + side] = socket(elbow)
        return joints


if __name__ == "__main__":
    selected = sys.argv[1:] or list(Melee.clips)
    if set(selected) - Melee.clips.keys():
        raise SystemExit("Unknown melee clip")
    render(ROOT, Melee, "player", "art_07", selected)
