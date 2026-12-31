"""ART-07. Independent gait, recoil, reach and collapse tracks for the street proof."""

from math import atan2, cos, pi, sin, tau

from mathutils import Quaternion, Vector

from artgen import palette as p
from model import Sockets, Worker, X, Y, Z, bend, curve, socket


class Player(Worker):
    clips = dict(Worker.clips, idle=("loop", 4, 0, 0), aim=("loop", 2, 0, 0),
                 run=("gait", 0.6, 2.6, 0), stagger=("once", 0.5, 0, 0), dead=("hold", 1, 0, 0))
    infected = False

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        _, _, stride, strike = self.clips[clip]
        sick = self.infected
        fast = clip in ("chase", "run")
        sway = sin(tau * t) if stride else 0
        breath = sin(tau * t) if clip in ("aim", "idle") else 0
        recoil = curve(t, (0, 0), (.24, 1), (.59, .54), (.88, -.09), (1, 0)) if clip == "stagger" else 0
        wind = curve(t, (0, 0), (.23, -.56), (strike, 1), (.69, .37), (1, 0)) if strike else 0
        sweep = curve(t, (0, 0), (.23, -.29), (strike, .14), (.61, .47), (1, 0)) if strike else 0
        pitch = curve(t, (0, 0), (.22, -.11), (.75, 1.59), (.88, 1.43), (1, pi/2)) if clip.startswith("dead") else 0
        pitch *= -1 if clip == "dead_back" else 1
        fall = abs(sin(pitch))
        turn = Quaternion(Y, pitch)
        base = Z * .85

        def place(pt: Vector) -> Vector:
            return turn @ (pt - base) + base - Z * (.64 * fall)

        # A cheek turns to the floor as the shoulder takes the weight.
        yaw = (.97 if pitch > 0 else -.97) * fall if sick else 0
        neck = Quaternion(Z, yaw)
        facing = turn @ (neck @ X)
        expose = self.volume

        def tilted(layer: str, center: Vector, radii: tuple, colour: tuple, cell: int = 3,
                   rotation: Quaternion | None = None, **kwargs: object) -> None:
            local = rotation or Quaternion()
            if layer == "head" and yaw:
                center = head + neck @ (center - head)
                local = neck @ local
            expose(layer, place(center), radii, colour, cell, turn @ local, **kwargs)

        self.volume = tilted
        twist = .21 * sway + .5 * sweep - .39 * recoil + .046 * breath
        hips = Vector((.035 * wind - .08 * recoil, sway * .045, .855 - .03 * sick
                       - .05 * recoil - (.049 if fast else .026) * cos(2 * tau * t) * bool(stride)))
        lean = .052 + .097 * sick + .078 * fast + .115 * wind - .154 * recoil
        chest = hips + Vector((lean, -.031 * sway + .03 * breath, .51 + .015 * breath - .31 * abs(lean)))
        head = chest + Vector((.07 + .086 * sick, .037 * breath + .015 * sway, .24 - .115 * sick))
        back = chest - X * .21
        joints = dict(torso=socket(place(chest), twist), back=socket(place(back)),
                      head=socket(place(head), atan2(facing.y, facing.x)),
                      mouth=socket(place(head + neck @ (X * .13) - Z * .065)))
        self.volume("legs", hips, (.16, .21, .13), p.DENIM)
        if sick:
            self.crown(head, twist)
            clothes = (("body", p.BRICK), ("body_coat", p.CLOTH_BLUE))
        else:
            self.helmet(head)
            self.pack(back, sway, wind * .12, dt)
            clothes = (("body", p.JACKET),)
        for layer, colour in clothes:
            self.volume(layer, chest - Z * .16, (.19, .26, .32), colour, 3,
                        Quaternion(Z, twist), box=True)
            if sick:
                for k in range(-2, 3):
                    self.volume(layer, chest + Vector((-.115, k * .079, .148)),
                                (.061, .016, .018), p.CLOTH_BROWN if layer == "body" else p.STEEL_DARK)
                self.volume(layer, chest + Vector((-.11, .13, .15)), (.092, .053, .049), p.BONE, 4)
        for sign, side in ((1, "l"), (-1, "r")):
            phase = (t + (.5 if sign < 0 else 0)) % 1
            if stride:
                stance = .34 if fast else .5
                step = stride * (stance / 2 - phase + curve(phase, (stance, 0), (1, 1)))
                lift = (.27 if fast else .135) * sin(pi * max(0, phase - stance) / (1 - stance))
            else:
                step, lift = sign * .15 * (1 - fall), fall * (.23 if sign == 1 else .05)
            foot = Vector((step, sign * (.115 + .16 * fall), .075 + lift))
            hip = hips + Y * sign * .115
            knee = bend(hip, foot, X + Y * sign * (.12 + fall), .46)
            self.bone("legs", hip, knee, .107, p.DENIM)
            self.bone("legs", knee, foot, .085, p.DENIM)
            self.volume("legs", foot + X * .055, (.155, .078, .073), p.LEATHER, box=True)
            joints["foot_" + side] = socket(place(foot))
            joints["knee_" + side] = socket(place(knee))
            shoulder = chest + Quaternion(Z, twist) @ (Y * sign * .25)
            if not sick:
                self.bone("body", back + Y * sign * .14, shoulder + Z * .06, .035, p.LEATHER)
            # Oppose the leading leg. The Husk reaches with a dragging left arm.
            reach = .26 + .113 * sick + .035 * breath - .17 * recoil
            if stride:
                reach -= sign * (.125 if sick else .24) * cos(tau * t)
            if clip == "aim":
                reach = (.62 if sign < 0 else .44) + .008 * breath
            reach += wind * ((.27 if sick else .36) if sign < 0 else -.18)
            spread = sign * ((.083 if sick else -.062) + .27 * fall + .16 * recoil)
            cross = sweep if sign < 0 else sweep * -.18
            hand = shoulder + Vector((reach * (1 - fall), spread + cross,
                                      -.33 + .29 * wind + .24 * (clip == "aim") + .24 * fall))
            elbow = bend(shoulder, hand, Vector((-.55, sign * .65, -1)), .345)
            angle = atan2(hand.y - elbow.y, hand.x - elbow.x) * .32 + cross
            if clip == "aim":
                angle = 0
            for layer, colour in clothes:
                self.sleeve(layer, colour, shoulder, elbow, hand, angle, sign)
            joints["hand_" + side] = socket(place(hand), angle)
            joints["elbow_" + side] = socket(place(elbow))
        self.volume = expose
        return joints

    def sleeve(self, layer: str, colour: tuple, shoulder: Vector, elbow: Vector,
               hand: Vector, angle: float, sign: int) -> None:
        palm = Quaternion(Z, angle)
        sick = self.infected
        skin = p.BONE_SHADE if sick else p.SKIN
        self.bone(layer, shoulder, elbow, .108, colour)
        self.bone(layer, elbow, hand, .087, skin if sick and layer == "body" else colour)
        for i in (.32, .62, .83) if sick else (.67,):
            stripe = (p.CLOTH_BROWN if layer == "body" else p.STEEL_DARK) if sick else p.REFLECTOR
            self.bone(layer, shoulder.lerp(elbow, i), shoulder.lerp(elbow, i + .07), .107, stripe)
        self.bone(layer, elbow.lerp(hand, .88), hand, .075, skin if sick else p.JACKET_DARK)
        self.volume(layer, hand, (.075, .06, .047), skin if sick else p.LEATHER, 4, palm)
        for i, size in enumerate((.092, .111, .10, .086)):
            root = hand + palm @ Vector((.039, sign * (i - 1.5) * .025, 0))
            tip = root + palm @ Vector((size - .03, (i - 1.5) * .023 * sick, -.018))
            self.bone(layer, root, tip, .014, skin, 4)
        self.bone(layer, hand, hand + palm @ Vector((.065, -sign * .07, .01)), .023, skin, 4)

    def crown(self, head: Vector, twist: float) -> None:
        self.volume("head", head, (.145, .119, .159), p.BONE_SHADE, 4)
        self.volume("head", head - X * .073, (.117, .123, .134), p.BRUISE, 4)
        for i in range(7):
            rot = Quaternion(Z, twist + (i - 3) * .52)
            scale = .067 - abs(i - 3) * .007
            self.volume("head", head + rot @ (X * .09) + Z * .117,
                        (scale, .037, .065), p.BONE, 4, rot)
        self.volume("head", head + Vector((-.047, .035, .146)), (.044, .06, .034), p.BONE, 4)


class Husk(Player):
    layers = ["legs", "body", "head", "body_coat"]
    variants = {"body_coat": "body"}
    infected = True
    clips = dict(idle=("loop", 3.5, 0, 0), walk=("gait", 1.3, .95, 0), chase=("gait", .7, 1.5, 0),
                 attack=("strike", .8, 0, .44), stagger=("once", .5, 0, 0),
                 dead=("hold", .9, 0, 0), dead_back=("hold", .9, 0, 0))
