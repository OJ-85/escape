"""One overhead exposure per pair. This review sheet never replaces either actor's atlas."""

import argparse
import json
from math import radians
from pathlib import Path
from unittest.mock import patch

import bpy
from mathutils import Quaternion, Vector

import atlas
import camera
from artgen import palette as p
from model import Worker, X, Y, Z, bend, curve, socket
from render import render
from tracks import ROOT, timing

PAIRS = dict(takedown="taken_behind", takedown_blunt="taken_behind",
             takedown_drop="taken_drop", takedown_sleeper="taken_sleeper")
CLOTH = dict(player=p.JACKET, husk=p.CLOTH_GREEN, sprinter=p.BRICK, human=p.CLOTH_BLUE,
             companion=p.LINEN, crawler=p.BRUISE)


def load(actor):
    path = ROOT / ("content/rigs/" + actor + ".json")
    return {a["name"]: a["tracks"] for a in json.loads(path.read_text())["animations"]}


def sample(tracks, t):
    pose = {}
    for track in tracks:
        keys = track["keys"]
        for a, b in zip(keys, keys[1:]):
            if t <= b[0]:
                u = curve(t, (a[0], 0), (b[0], 1))
                pose[track["target"]] = Vector(a[1:]).lerp(Vector(b[1:]), u)
                break
    return pose


class Pair(Worker):
    layers = ["body"]
    clips = {}
    pairs = {}
    tracks = {}

    def figure(self, actor, clip, t, origin, face, grab=None):
        data = self.tracks["player" if actor == "companion" else actor]
        joints = sample(data[clip], t)
        coat = CLOTH[actor]
        crouch = actor == "crawler"
        down = 1 - t if actor == "companion" else 0
        if clip.startswith("taken_"):
            down = curve(t, (0, 0), (.72, .12), (1, 1))
        dx, dy, yaw = joints.get("torso", (0, 0, 0))
        twist = Quaternion(Z, -radians(yaw))
        low = 1 if crouch else down
        hips = origin + Z * (.853 - low*.715)
        chest = hips + Vector((face*(dx + .06 + .36*low), -dy, .47*(1-low)))
        self.bone("body", hips, chest, .153, coat)
        self.volume("body", chest, (.177, .243, .154), coat, 3, twist, box=actor=="human")
        hx, hy, _ = joints.get("head", (.05, 0, 0))
        head = chest + Vector((face*(.087 + hx*.64 + .14*low), -hy, .261*(1-low)))
        hat = dict(player=p.HELMET, human=p.CLOTH_BLUE, companion=p.LEATHER)
        self.volume("body", head, (.136, .119, .151), p.SKIN if actor in hat else p.BONE_SHADE)
        self.volume("body", head + Z*.091, (.144,.144,.118), hat.get(actor,p.BLOOD_DARK))
        self.volume("body", head + X*face*.133, (.042,.066,.059), p.SKIN)
        if actor == "player":
            self.bone("body", head + Z*.21 - Y*.123, head + Z*.21 + Y*.123, .019, p.REFLECTOR)
        points = dict(torso=chest, head=head)
        for side, sign in (("l", 1), ("r", -1)):
            hip = hips + sign * .113 * Y
            fx, fy, _ = joints.get("leg_" + side, (0, 0, 0))
            foot = origin + Vector((face*(fx-.06-low*.34),sign*.132-fy,.065))
            knee = bend(hip, foot, face*X + sign*.3*Y, .43)
            self.bone("body", hip, knee, .094, p.DENIM)
            self.bone("body", knee, foot, .079, p.DENIM)
            self.volume("body", foot, (.128,.075,.062), p.LEATHER)
            shoulder = chest + twist @ Y*sign*.227
            ax, ay, _ = joints.get("hand_" + side, (0, 0, 0))
            hand = shoulder + Vector((face*(.33+ax), -sign*.05-ay,-.156*(1-low)))
            if grab and side=="l":
                hand = hand.lerp(*grab)
            elbow = bend(shoulder, hand, -face*.52*X + sign*Y - Z*.37, .31)
            self.bone("body", shoulder, elbow, .089, coat)
            self.bone("body", elbow, hand, .068, coat)
            self.volume("body", hand, (.075,.056,.049), p.SKIN)
            if clip == "takedown" and side == "r":
                self.bone("body", hand, hand+X*.189+Y*.133, .021, p.STEEL)
            points["hand_"+side] = hand
            points["foot_"+side] = foot
        return points

    def pose(self, key, t, dt):
        actor, one, two = self.pairs[key]
        falling = one == "takedown_drop"
        meet = .84 if falling else .31
        weight = curve(t, (0, 0), (meet, 1), (.87, 1), (1, 0))
        if actor == "crawler":
            weight = 1 if one == "gripped" else curve(t,(0,1),(.34,0))
            a = self.figure("player",one,t,-X*.376,1)
            b = self.figure(actor,two,t,X*.456,-1,(a["foot_l"],weight))
        else:
            rescue = actor == "companion"
            b = self.figure(actor,two,t,X*.346,-1 if rescue else 1)
            point = b["hand_l" if rescue else "torso"]
            approach = -.34 - .161*(1-weight)
            lift = .89*(1-t)**2 if falling else 0
            a = self.figure("player",one,t,X*approach+Z*lift,1,(point,weight))
        return {prefix+k: socket(v) for prefix, person in (("",a),("other_",b))
                for k,v in person.items()}


def bake(out):
    if out == ROOT or ROOT in out.parents or (out / "content/rigs/pair.json").exists():
        raise ValueError("Choose a fresh output directory outside the release project")
    times = timing()
    Pair.tracks = {k: load(k) for k in CLOTH if k!="companion"}
    for actor in ("husk", "sprinter", "human"):
        for first, second in PAIRS.items():
            if second in Pair.tracks[actor]:
                Pair.pairs[actor+"_"+first] = actor, first, second
    Pair.pairs.update(rescue=("companion","rescue","rise"), gripped=("crawler","gripped","grip"),
                      break_free=("crawler","break_free","thrown_off"))
    Pair.clips = {k: (*times["player",a],0,0) for k,(_,a,_) in Pair.pairs.items()}
    with patch.object(camera,"SIDE",448), patch.object(atlas,"SIDE",448):
        render(out,Pair,"pair","art_15",list(Pair.clips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out",type=Path)
    bake(parser.parse_args().out.resolve())
