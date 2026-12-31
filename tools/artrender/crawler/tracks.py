"""Both hands haul the ribs forward. The legs can only follow."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RIG = ROOT / "content/rigs/crawler.json"
JOINTS = ("hand_l", "hand_r", "head", "torso", "body")
ZERO = (0, 0, 0)


def pose(left=ZERO, right=ZERO, face=ZERO, chest=ZERO, hips=ZERO):
    return left, right, face, chest, hips


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-18"}


def build():
    times = timing()
    rig = json.loads(RIG.read_text())
    clips = {}
    if not any(p["name"] == "leg_r" for p in rig["parts"]):
        rig["parts"].insert(1, dict(rig["parts"][0], name="leg_r", at_m=[-.21, .08]))

    def add(name, *keys, strike=0):
        mode, seconds = times[name]
        kind = {"hold": "hold", "gait": "gait", "loop": "stance"}.get(mode, "action")
        if name == "chase":
            kind = "stance"
        tracks = [dict(target=target, keys=[[t, *frame[i]] for t, frame in keys])
                  for i, target in enumerate(JOINTS) if any(frame[i] != ZERO for _, frame in keys)]
        if mode in ("gait", "loop"):
            for track in tracks:
                track["keys"].append([1, *track["keys"][0][1:]])
        clips[name] = dict(name=name, mode=kind, seconds=seconds, tracks=tracks)
        if strike:
            clips[name]["strike"] = strike

    def drag(name, stride, sway):
        clip = clips[name]
        clip["mode"] = "gait"
        if stride:
            clip["stride_m"] = stride
        # Absolute leg angles live on the base gait. All other poses add to it.
        for side, sign in (("l", 1), ("r", -1)):
            angle = 180 + sign * 11
            keys = [[0, 0, 0, angle], [.32, -.013, 0, angle - sway],
                    [.79, .017, 0, angle + sway], [1, 0, 0, angle]]
            clip["tracks"].append(dict(target="leg_" + side, keys=keys))

    rest = pose()
    listen = pose((.044, .017, -9), (-.102, .04, 22), (.032, -.041, -25), (.012, -.012, -5))
    flinch = pose((-.142, -.064, -40), (-.17, .11, 51), (-.098, .074, 47),
                  (-.087, .04, 11), (-.079, .02, 7))
    stretch = pose((.102, .046, 7), (.094, -.076, -12), (.116, -.022, -6), (.1, 0, -2))
    close = pose((.064, .101, 46), (.067, -.109, -40), (.156, .015, 7), (.081, .007, 2))
    tug = pose((.088, .088, 26), (.089, -.119, -31), (.064, -.019, -17), (.056, 0, -2))
    splay = pose((-.236, -.178, -77), (-.062, .19, 53), (.045, -.016, -41),
                 (.025, .02, -14), (.063, -.039, -16))
    limp = pose((-.336, -.207, -99), (-.158, .154, 68), (.02, .057, 64),
                (-.024, .031, 15), (-.073, 0, 13))
    coil = pose((-.143, -.086, -45), (-.139, .021, 16), (-.07, .018, 19), (-.048, 0, 4))
    # A two-finger twitch precedes the second hand. Keep the head still until both move.
    twitch = pose((.08, .045, 19))
    hook = pose((.096, .022, 6), (.058, -.046, -19))
    add("hidden", (0, rest), (.27, pose((.008, .015, 3))), (.31, twitch), (.38, rest),
        (.74, pose(right=(.026, -.021, -13))), (.81, pose(right=(-.024, 0, 0))))
    add("grab", (0, rest), (.16, twitch), (.28, hook), (.45, coil), (.83, stretch),
        (1, close), strike=.83)
    add("grip", (0, close), (.17, tug), (.54, pose((.074, .1, 29), (.073, -.097, -28),
        (.061, -.036, -28), (.066, 0, -2))), (.84, tug))
    add("thrown_off", (0, close), (.14, stretch), (.36, flinch), (.59, limp),
        (.81, coil), (1, rest))
    add("idle", (0, rest), (.42, pose(face=(.012, -.014, -6))),
        (.8, pose((.014, .016, 7), face=(-.011, .009, 7))))
    drag("idle", 0, 2)
    add("idle_b", (0, rest), (.28, listen), (.44, coil), (.51, twitch), (.62, hook), (1, rest))
    add("sleep", (0, coil), (.56, pose((-.125, -.067, -40), (-.132, .01, 11),
                                      (-.061, .014, 24), (-.04, .005, 5))))
    add("wake", (0, coil), (.19, twitch), (.41, listen), (.62, hook), (1, rest))
    add("notice", (0, rest), (.21, pose(face=(.034, -.04, -39))), (.57, listen), (1, rest))
    add("search", (0, listen), (.45, pose(right=(.044, 0, 4), face=(.063, .056, 58))),
        (.74, pose(face=(.012, .032, 18))))
    add("chase", (0, pose(face=(.031, -.02, -11))), (.43, pose(face=(.076, .023, 10))),
        (.68, pose(face=(.02, .017, 5))))
    for name, stride, pull in (("walk", .61, .177), ("run", .73, .236)):
        add(name, (0, pose((.074, -.07, -12), (-pull, .053, 41), (.01, -.02, -13),
                           (-.036, -.021, -6))),
            (.32, pose((-.129, .034, 12), (-.117, .118, 49), (.065, 0, 3), (.051, .012, 4))),
            (.53, pose((-pull, -.08, -43), (.088, .03, 6), (.032, .027, 22), (-.042, .024, 8))),
            (.84, pose((-.106, -.123, -53), (-.147, -.04, -17), (.053, .012, 4), (.064, 0, -2))))
        drag(name, stride, 6 if name == "walk" else 10)
    add("attack", (0, rest), (.29, coil), (.45, stretch), (.59, close), (.75, tug), (1, rest),
        strike=.45)
    add("attack_b", (0, rest), (.36, flinch), (.56, pose((-.118, -.157, -66),
        (.1, -.048, -18), (.103, .031, 15), (.092, 0, 4))), (.78, tug), (1, rest), strike=.56)
    add("door", (0, rest), (.41, coil), (.54, stretch), (.64, flinch), (1, rest), strike=.54)
    add("miss", (0, stretch), (.34, splay), (.67, coil), (1, rest))
    add("stagger", (0, rest), (.19, flinch), (.61, coil), (1, rest))
    add("stagger_back", (0, rest), (.23, splay), (.51, limp), (1, rest))
    add("knocked_down", (0, rest), (.3, flinch), (.71, splay), (1, limp))
    add("rise", (0, limp), (.28, coil), (.57, hook), (.87, listen), (1, rest))
    add("dead", (0, rest), (.2, splay), (.51, stretch), (.83, tug), (1, splay))
    add("dead_back", (0, rest), (.16, flinch), (.48, coil), (.76, listen), (1, limp))
    add("dead_blast", (0, rest), (.32, splay), (.54, flinch), (.83, limp),
        (1, pose((-.43, -.133, -120), (-.28, .18, 83), (-.011, -.04, -55),
                 (-.048, -.02, -15), (-.19, .034, -39))))
    rig["animations"] = [clips[k] for k in times]
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    build()
