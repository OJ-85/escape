"""Both halves use one phase. The left hand finds the shoulder before the right commits."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
JOINTS = ("torso", "head", "hand_l", "hand_r", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {(r[0], r[1]): (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-15"}


def pose(chest=ZERO, head=ZERO, left=ZERO, right=ZERO, leg_l=ZERO, leg_r=ZERO):
    return chest, head, left, right, leg_l, leg_r


REST = pose()
LOW = pose((.034, -.019, -8), (.066, -.029, -21), (-.132, -.048, -25), (-.181, .049, 36))
HOOK = pose((.087, -.024, 8), (.095, .032, 18), (.088, .042, 34), (-.226, .061, 68))
CUT = pose((.114, .014, -9), (.097, -.021, -18), (.078, .036, 46), (.083, -.074, -12))
TURN = pose((.069, -.017, -21), (.078, -.051, -8), (.055, .061, 62), (-.047, -.132, -42))
PULL = pose((-.044, -.013, -13), (.015, .034, 12), (.065, .043, 38), (-.104, .093, 35))
BRACE = pose((-.082, -.016, 7), (-.139, .009, 14), (-.178, -.219, -53), (-.065, .209, 66))
KNEEL = pose((.102, .009, -8), (.186, -.028, -22), (.069, .081, 37), (.04, -.055, 9),
             (-.123, 0, 7), (.162, .045, -8))
TWIST = pose((.034, -.034, 27), (.1, .011, 23), (-.124, -.224, -67), (-.287, .155, 78))


def actions(actor):
    if actor == "player":
        return {
            "takedown": [(0, REST), (.16, LOW), (.33, HOOK), (.46, CUT), (.61, TURN),
                         (.74, PULL), (.89, LOW), (1, REST)],
            "takedown_blunt": [(0, REST), (.18, LOW), (.34, HOOK), (.53, PULL),
                               (.67, CUT), (.76, KNEEL), (.88, TURN), (1, REST)],
            "takedown_sleeper": [(0, REST), (.19, LOW), (.37, KNEEL), (.56, CUT),
                                 (.74, KNEEL), (.92, LOW), (1, REST)],
            "takedown_drop": [(0, BRACE), (.22, TWIST), (.48, LOW), (.65, HOOK),
                              (.84, CUT), (.96, KNEEL), (1, KNEEL)],
            "gripped": [(0, LOW), (.19, BRACE), (.41, TWIST), (.72, LOW), (.86, PULL), (1, LOW)],
            "break_free": [(0, LOW), (.21, BRACE), (.43, pose((-.073, .027, 13),
                            (-.069, .044, 15), (-.207, -.073, -68), (-.17, .24, 79),
                            (.386, .032, 14), (-.112, .012, -14))), (.66, TWIST), (.81, LOW), (1, REST)],
            "rescue": [(0, REST), (.18, LOW), (.33, KNEEL), (.59, CUT), (.8, PULL),
                       (.93, LOW), (1, REST)],
        }
    lean = dict(human=.04, husk=.118, sprinter=.174)[actor]
    fold = pose((lean, .04, 22), (lean+.12, .106, 49), (-.069, -.143, -46), (-.266, .22, 61))
    caught = pose((-.057, .02, -14), (-.132, -.063, -47), (-.215, -.171, -92), (-.116, .101, 48))
    resist = pose((-.033, -.047, 13), (-.078, .061, 31), (-.262, -.11, -87), (-.291, .051, 84))
    sleep = pose((-.019, .026, 7), (-.089, .02, 19), (-.166, .138, 21), (-.207, -.05, -45))
    fall = pose((.079, .02, 4), (lean+.18, .046, 63), (-.108, -.263, -74), (-.277, .247, 96),
                (-.197, -.041, -158), (-.238, .016, 173))
    return {
        "taken_behind": [(0, REST), (.2, sleep), (.34, caught), (.52, resist),
                         (.68, caught), (.86, fold), (1, fall)],
        "taken_sleeper": [(0, sleep), (.28, sleep), (.49, caught), (.62, resist), (.76, fold), (1, fall)],
        "taken_drop": [(0, REST), (.61, REST), (.83, caught), (.94, fold), (1, fall)],
    }


def build():
    for actor in ("player", "husk", "sprinter", "human"):
        path = ROOT / f"content/rigs/{actor}.json"
        data = json.loads(path.read_text())
        clips = {a["name"]: a for a in data["animations"]}
        for (who, key), (mode, duration) in timing().items():
            if who != actor:
                continue
            keys = actions(actor)[key]
            tracks = [dict(target=name, keys=[[t, *frame[i]] for t, frame in keys])
                      for i, name in enumerate(JOINTS)
                      if any(frame[i] != ZERO for _, frame in keys)]
            clips[key] = dict(name=key, mode="stance" if mode == "loop" else "action",
                              seconds=duration, tracks=tracks)
        data["animations"] = list(clips.values())
        path.write_text(json.dumps(data, sort_keys=True, separators=(",", ":"))+"\n")


if __name__ == "__main__":
    build()
