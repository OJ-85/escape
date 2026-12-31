"""A line worker, economical and tired. One hand stays ready even on the walk."""

from math import atan2, cos, pi, sin, sqrt, tau

from mathutils import Quaternion, Vector

from artgen import palette as p
from camera import Camera

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
Sockets = dict[str, list[float]]


def curve(t: float, *keys: tuple[float, float]) -> float:
    for (a, start), (b, end) in zip(keys, keys[1:]):
        if t <= b:
            u = max(0, (t - a) / (b - a))
            return start + (end - start) * u * u * (3 - 2 * u)
    return keys[-1][1]


class Spring:
    def __init__(self) -> None:
        self.offset = self.velocity = 0.0

    def follow(self, target: float, dt: float) -> float:
        for _ in range(6):
            self.velocity += ((target - self.offset) * 145 - 13 * self.velocity) * dt / 6
            self.offset += self.velocity * dt / 6
        return self.offset


def bend(a: Vector, b: Vector, pole: Vector, length: float) -> Vector:
    # Equal half lengths. Project the bend direction into the joint plane.
    delta = b - a
    side = (pole - pole.project(delta)).normalized()
    return (a + b) / 2 + side * sqrt(max(0, length ** 2 - delta.length_squared / 4))


def socket(point: Vector, angle: float = 0) -> list[float]:
    return [round(k, 4) for k in (point.x, -point.y, -angle, point.z)]


class Worker:
    layers = ["legs", "body", "head"]
    clips = {"walk": ("gait", 1.0, 1.5, 0.0), "attack_light": ("strike", 0.45, 0.0, 0.46)}

    def __init__(self, camera: Camera):
        self.volume = camera.volume
        self.strap = Spring()

    def bone(self, layer: str, a: Vector, b: Vector, radius: float, colour: tuple,
             cell: int = 3) -> None:
        delta = b - a
        self.volume(layer, (a + b) / 2, (delta.length / 2 + radius * 0.55, radius, radius),
                    colour, cell, X.rotation_difference(delta))

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        walk = clip == "walk"
        sway = sin(tau * t) if walk else 0
        # The hips commit first. Shoulder, reaching hand and loose strap follow.
        drive = 0 if walk else curve(t, (0, 0), (0.20, -0.07), (0.40, 0.14), (0.63, 0.10), (1, 0))
        swing = 0 if walk else curve(t, (0, 0), (0.25, -0.21), (0.46, 0.32), (0.63, 0.12), (1, 0))
        twist = sway * 0.12 + swing
        hips = Vector((drive * 0.25, sway * 0.045, 0.87 - cos(2 * tau * t) * 0.026 if walk else 0.85))
        chest = hips + Vector((0.045 + drive, -0.032 * sway, 0.51 - abs(drive) * 0.28))
        head = chest + Vector((0.075, 0.015 * sway, 0.24))
        back = chest - X * 0.21
        joints = dict(torso=socket(chest, twist), back=socket(back), head=socket(head),
                      mouth=socket(head + X * 0.13 - Z * 0.065))
        self.volume("legs", hips, (0.16, 0.21, 0.13), p.DENIM)
        self.volume("body", chest - Z * 0.17, (0.14, 0.21, 0.28), p.SKIN, 4)
        self.volume("body", chest - Z * 0.16, (0.19, 0.26, 0.32), p.JACKET,
                    rotation=Quaternion(Z, twist), box=True)
        strap = self.pack(back, sway, drive, dt)
        for sign, side in ((1, "l"), (-1, "r")):
            shoulder = chest + Quaternion(Z, twist) @ (Y * sign * 0.25)
            self.bone("body", back + Y * sign * 0.14, shoulder + Z * 0.06, 0.035, p.LEATHER)
            self.bone("body", back + Y * sign * 0.14, back + Vector((-0.15, sign * 0.14 + strap, -0.2)),
                      0.018, p.LEATHER)
            phase = (t + (0.5 if sign < 0 else 0)) % 1
            if walk:
                step = 1.5 * (0.25 - phase)
                if phase > 0.5:
                    step += curve(phase, (0.5, 0), (1, 1.5))
                lift = max(0, -sin(phase * tau)) * 0.16
            else:
                step, lift = sign * 0.16, 0
            ankle = Vector((step, sign * 0.115, 0.075 + lift))
            hip = hips + Y * sign * 0.115
            knee = bend(hip, ankle, X + Y * sign * 0.12, 0.465)
            self.bone("legs", hip, knee, 0.107, p.DENIM)
            self.bone("legs", knee, ankle, 0.085, p.DENIM)
            self.volume("legs", ankle + X * 0.055, (0.155, 0.078, 0.073), p.LEATHER, box=True)
            joints["foot_" + side] = socket(ankle)
            joints["knee_" + side] = socket(knee)

            movement = swing if sign < 0 else -swing * 0.45
            reach = 0.285 - sign * 0.205 * cos(tau * t) if walk else 0.28 + movement
            hand = shoulder + Vector((reach, -sign * 0.07 + movement * 0.23, -0.33 + movement))
            elbow = bend(shoulder, hand, Vector((-0.55, sign * 0.65, -1)), 0.345)
            self.bone("body", shoulder, elbow, 0.108, p.JACKET)
            self.bone("body", elbow, hand, 0.087, p.JACKET)
            self.bone("body", elbow.lerp(hand, 0.64), elbow.lerp(hand, 0.71), 0.085, p.REFLECTOR)
            self.bone("body", elbow.lerp(hand, 0.88), hand, 0.075, p.JACKET_DARK)
            angle = atan2(hand.y - elbow.y, hand.x - elbow.x) * 0.4
            palm = Quaternion(Z, angle)
            self.volume("body", hand, (0.077, 0.06, 0.045), p.LEATHER, 4, palm)
            for i, length in enumerate((0.093, 0.107, 0.101, 0.082)):
                root = hand + palm @ Vector((0.039, sign * (i - 1.5) * 0.024, 0))
                tip = root + palm @ Vector((length - 0.03, 0, -0.018))
                self.bone("body", root, tip, 0.014, p.SKIN, 4)
            self.bone("body", hand, hand + palm @ Vector((0.065, -sign * 0.07, 0.01)), 0.023, p.SKIN, 4)
            joints["hand_" + side] = socket(hand, angle)
            joints["elbow_" + side] = socket(elbow)
        self.helmet(head)
        return joints

    def pack(self, back: Vector, sway: float, drive: float, dt: float) -> float:
        self.volume("body", back, (0.12, 0.20, 0.26), p.CLOTH_GREEN, box=True)
        self.volume("body", back + Z * 0.248, (0.111, 0.184, 0.035), p.CLOTH_GREEN, box=True)
        for side in (-1, 1):
            buckle = back + Y * side * 0.104 + Z * 0.277
            self.volume("body", buckle, (0.116, 0.023, 0.015), p.LEATHER, box=True)
            self.volume("body", buckle + X * 0.047, (0.024, 0.028, 0.021), p.STEEL, 0, box=True)
        strap = self.strap.follow(sway * 0.05 - drive * 0.46, dt)
        cable = back + Vector((-0.013 + strap * 0.4, -0.119, 0.319))
        for i in range(16):
            turn = Quaternion(Z, i * tau / 16)
            self.volume("body", cable + turn @ (X * 0.074), (0.023, 0.032, 0.019),
                        p.PAINT_YELLOW, 2, turn)
        self.volume("body", cable + Y * 0.074, (0.019, 0.028, 0.024), p.RUBBER, box=True)
        return strap

    def helmet(self, head: Vector) -> None:
        self.volume("head", head, (0.135, 0.116, 0.16), p.SKIN, 4)
        self.volume("head", head - X * 0.045, (0.128, 0.123, 0.139), p.LEATHER, 3)
        self.volume("head", head + Z * 0.052, (0.182, 0.17, 0.06), p.JACKET_DARK, 2)
        self.volume("head", head + Z * 0.08, (0.174, 0.16, 0.12), p.HELMET, 2, shine=34)
        self.volume("head", head + Z * 0.076 + X * 0.04, (0.19, 0.17, 0.02), p.HELMET, 2)
        for side in (-1, 1):
            self.volume("head", head + Vector((0, side * 0.069, 0.179)), (0.113, 0.013, 0.014), p.JACKET, 2)
        self.volume("head", head + Vector((0.17, 0, 0.15)), (0.047, 0.055, 0.04), p.STEEL_DARK, 0, box=True)
        self.volume("head", head + Vector((0.211, 0, 0.15)), (0.011, 0.04, 0.033), p.REFLECTOR, 7, shine=82)


class Machine:
    layers = ["body"]
    clips = {"door": ("hold", 0.6, 0, 0), "generator": ("loop", 0.5, 0, 0), "turret": ("loop", 2, 0, 0)}

    def __init__(self, camera: Camera):
        self.volume = camera.volume

    def pose(self, clip: str, t: float, dt: float) -> Sockets:
        door = clip == "door"
        angle = curve(t, (0, 0), (1, pi / 2)) if door else sin(t * tau)
        pivot = (-0.5 * X if door else Vector()) + Z * 0.5
        rotation = Quaternion(Z, angle)
        self.volume("body", pivot, (0.06, 0.06, 0.5) if door else (0.4, 0.3, 0.2), p.STEEL_DARK, 0, box=True)
        if not door:
            for x in (-0.34, 0.34):
                for y in (-0.235, 0.235):
                    self.volume("body", pivot + Vector((x, y, 0.202)), (0.032, 0.032, 0.024), p.STEEL, 0)
        if clip == "generator":
            self.volume("body", pivot + Z * 0.2, (0.24, 0.24, 0.014), p.RUBBER)
            self.volume("body", pivot + Z * 0.266, (0.059, 0.059, 0.043), p.RUST, 0)
            for x in (-0.31, 0.31):
                self.volume("body", pivot + Vector((x, 0, 0.2)), (0.042, 0.18, 0.035), p.HAZARD, 2, box=True)
            self.volume("body", pivot + Z * 0.22, (0.26, 0.055, 0.04), p.STEEL, 0, Quaternion(Z, t*tau))
        else:
            self.volume("body", pivot + rotation @ (X * 0.5) + Z * 0.28, (0.5, 0.07, 0.1),
                        p.WOOD if door else p.STEEL, 6 if door else 0, rotation, box=True)
            if door:
                self.volume("body", pivot + rotation @ Vector((0.89, 0.06, 0.4)), (0.06, 0.06, 0.05), p.STEEL, 0)
            else:
                self.volume("body", pivot + Z * 0.26, (0.24, 0.24, 0.12), p.RUBBER)
                self.volume("body", pivot + Z * 0.36, (0.23, 0.17, 0.09), p.CLOTH_GREEN, 2, rotation, box=True)
                self.volume("body", pivot + rotation @ Vector((0.95, 0, 0.28)), (0.07, 0.09, 0.13),
                            p.STEEL_DARK, 0, rotation, box=True)
        return {"pivot": socket(pivot, angle)}
