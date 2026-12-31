"""Player hand and rest motions for the puppet, including the survivor wardrobe."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PARTS = ("hand_r", "hand_l", "torso", "head", "leg_l", "leg_r", "pack")
ZERO = (0, 0, 0)


def pose(r=ZERO, l=ZERO, body=ZERO, head=ZERO, left=ZERO, right=ZERO):
    return r, l, body, head, left, right, body


def update():
    path = ROOT / "content/rigs/player.json"
    data = json.loads(path.read_text())
    clips = {c["name"]: c for c in data["animations"]}
    with (ROOT / "docs/art/clips.csv").open() as source:
        timing = {row[1]: (row[3], float(row[4])) for row in csv.reader(source)
                  if row[2:3] == ["ART-14"]}

    def add(name, *points):
        kind, seconds = timing[name]
        mode = {"gait": "gait", "loop": "stance", "hold": "hold"}.get(kind, "action")
        tracks = []
        for i, part in enumerate(PARTS):
            if any(frame[i] != ZERO for _, frame in points):
                keys = [[t, *frame[i]] for t, frame in points]
                tracks.append(dict(target=part, keys=keys))
        entry = dict(name=name, seconds=seconds, mode=mode, tracks=tracks)
        if kind == "strike":
            entry["strike"] = .48
        if kind == "gait":
            # Keep the sound leg on the ground through five eighths of
            # the step, then hurry off the bad one. Each contact sweeps
            # exactly the ground distance covered during that interval.
            entry["stride_m"] = .50
            for track in tracks:
                if track["target"] not in ("leg_l", "leg_r"):
                    continue
                sound = track["target"] == "leg_l"
                span = 20 if sound else 12
                keys = []
                for i in range(33):
                    at = (i if sound else i - 20) % 32
                    u = min(1, at / span)
                    if at > span:
                        swing = (at - span) / (32 - span)
                        u -= swing * swing * (3 - 2 * swing)
                    x = (.5 - u) * span * entry["stride_m"] / 32
                    keys.append([i / 32, round(x, 5), 0 if sound else .018,
                                 round(8 * u if sound else 24 - 17 * u, 2)])
                track["keys"] = keys
        clips[name] = entry

    def cycle(name, first, *poses):
        frames = [first, *poses, first]
        add(name, *((round(i / (len(frames) - 1), 4), p) for i, p in enumerate(frames)))

    rest = pose()
    reach = pose((.19, -.07, -18), (-.12, -.18, -52), (.08, .02, -14), (.17, .01, -8))
    pull = pose((-.15, .12, 39), (.09, .04, 15), (-.04, -.04, 18), (-.06, -.06, 13))
    kneel = pose((.09, -.12, -43), (.13, .08, 24), (.12, 0, 9), (.23, .03, 18),
                 (.15, -.06, -25), (-.01, .04, 15))
    lift = pose((-.18, .09, 64), (-.09, -.06, -18), (-.1, -.02, 11),
                (-.13, -.03, 3), (-.08, -.04, -17), (.077, .035, 25))
    add("pick_up", (0, rest), (.42, reach), (.63, kneel), (1, rest))
    add("open_door", (0, rest), (.39, reach), (.77, pull), (1, rest))
    kick = pose((-.15, .24, 58), (.18, -.03, -6), (.03, -.025, -8),
                (-.03, -.02, -8), (-.03, -.03, -21), (.174, -.03, -8))
    add("kick_door", (0, rest), (.29, lift), (.48, kick), (.66, lift), (1, rest))
    cycle("search", kneel, reach, pose((-.09, -.17, -48), (.19, .13, 30),
          (.09, -.05, 19), (.18, -.07, -18)), pull)
    pin = pose((.04, -.11, -22), (.1, .1, 21), (.11, -.02, 4), (.2, -.01, -12),
               (.12, -.05, -20), (-.01, .03, 12))
    twist = pose((.1, -.09, 6), (.09, .09, 33), (.125, 0, 6), (.22, -.01, -5),
                 (.12, -.05, -20), (-.01, .03, 12))
    cycle("lockpick", pin, twist, pin, kneel, twist, kneel)
    high = pose((-.22, .18, 83), (.15, .09, 17), (-.03, -.03, 16), (.05, -.07, -15))
    nail = pose((.04, -.13, -19), (.16, .08, 21), (.07, .01, -7), (.14, .02, 2))
    add("barricade", (0, high), (.34, nail), (.47, rest), (.61, nail), (1, high))
    cycle("pry", reach, nail, pull, lift)
    cycle("craft", pin, high, nail, pin, twist, reach)
    cycle("repair", nail, twist, pull, kneel)
    # The right wrist winds around a left forearm held across the chest.
    arm = (.015, .18, 46)
    over = pose((.07, -.27, -77), arm, (.04, 0, 7), (.087, -.02, -18))
    under = pose((-.13, -.06, -113), arm, (.025, -.01, -6), (.071, .01, 13))
    press = pose((-.04, -.19, -53), arm, (.065, -.02, -9), (.12, -.03, -24))
    add("bandage", (0, rest), (.13, over), (.3, under), (.48, over), (.66, under),
        (.84, press), (1, rest))
    add("inject", (0, rest), (.24, under), (.41, press), (.75, press), (1, rest))
    mouth = pose((-.17, -.12, -92), (-.13, .06, 47), (-.01, .01, -8), (.01, .03, 18))
    tip = pose((-.24, -.1, -128), (-.05, -.02, 16), (-.08, .02, -3), (-.11, .03, 9))
    add("swallow", (0, rest), (.41, mouth), (.69, tip), (1, rest))
    add("eat", (0, rest), (.21, mouth), (.37, under), (.58, mouth), (.76, tip), (1, rest))
    add("torch_on", (0, rest), (.49, pose(l=(.14, .13, 31), head=(.03, -.03, -13))), (1, rest))
    ear = pose((-.25, .02, -83), (-.06, -.05, -6), (.02, .05, 12), (.04, .1, 38))
    cycle("radio", ear, pose((-.18, 0, -75), head=(.06, .08, 21)), ear, mouth)
    cycle("read", pose((.05, -.06, -8), (.05, .06, 15), head=(.08, -.01, -17)),
          pose((.09, -.08, -12), (.07, .05, 23), head=(.09, .02, 15)), nail)
    seat = pose((-.12, .09, 31), (-.08, -.11, -34), (-.05, .01, 8), (-.06, .01, 7),
                (.095, -.025, -10), (.104, .03, 14))
    lean = pose((-.24, .24, 70), (-.25, -.17, -67), (-.12, .04, -11), (-.2, .09, -23),
                (.04, .024, 5), (.03, .048, 19))
    flat = pose((-.31, .23, 104), (-.29, -.14, -98), (-.17, .02, -7), (-.4, .04, -30),
                (-.005, -.01, -18), (.003, .03, 11))
    side = pose((-.32, .21, 95), (-.3, -.12, -105), (-.15, .03, -3), (-.38, .05, -24),
                (.01, 0, -14), (.014, .03, 11))
    add("lie_down", (0, rest), (.32, seat), (.59, lean), (1, flat))
    cycle("sleep", flat, side)
    add("get_up", (0, flat), (.32, lean), (.51, seat), (.8, kneel), (1, rest))
    cycle("sit", seat, lean, seat, pose((-.09, .04, 15), (-.06, -.08, -21),
          head=(.05, .01, 20), left=(.135, -.025, -10), right=(.14, .03, 14)))
    cycle("warm_hands", pin, press, mouth, pin, twist)
    cycle("steer", pose((.12, -.03, -9), (-.03, -.02, -2), body=(.03, -.04, -13)),
          pose((-.04, .05, 15), (.14, .04, 12), body=(.04, .05, 16)))
    brace = pose((-.26, -.015, -134), (.09, -.1, -29), (.02, .04, -13), (.1, .05, -24))
    bent = pose((-.2, -.05, -122), (.01, -.12, -42), (.09, .06, -19), (.19, .09, -12))
    cycle("hurt_idle", brace, bent)
    drag = pose((-.23, 0, -119), (.1, -.07, -12), (.06, -.06, -15), (.1, -.08, -21),
                (-.12, -.02, -7), (.09, .015, 23))
    plant = pose((-.18, 0, -118), (-.1, -.05, -19), (.02, -.025, 12), (.07, -.06, 9),
                 (.145, -.02, -3), (-.1, .065, 31))
    add("limp", (0, plant), (.53, brace), (.74, drag), (1, plant))
    add("cough", (0, rest), (.22, mouth), (.32, bent), (.51, mouth), (.61, bent), (1, rest))
    add("turning", (0, brace), (.23, bent), (.34, pull), (.42, bent), (.81, mouth), (1, brace))
    add("change", (0, brace), (.2, bent), (.34, lift), (.45, kneel), (.69, tip),
        (.81, pull), (.89, tip), (1, reach))
    add("knocked_down", (0, rest), (.23, lift), (.64, flat), (.79, lean), (1, flat))
    add("rise", (0, flat), (.22, lean), (.47, seat), (.71, reach), (1, rest))
    add("dead_back", (0, rest), (.22, bent), (.71, flat), (.85, side), (1, flat))
    clips["dead"]["seconds"] = timing["dead"][1]
    data["animations"] = list(clips.values())
    path.write_text(json.dumps(data, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    update()
