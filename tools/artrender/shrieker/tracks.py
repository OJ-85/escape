"""The Shrieker folds its hands around its ribs until the air comes out."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RIG = ROOT / "content/rigs/shrieker.json"
JOINTS = ("torso", "head", "hand_l", "hand_r", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-19"}


def pose(chest=ZERO, head=ZERO, left=ZERO, right=ZERO, leg_l=ZERO, leg_r=ZERO):
    return chest, head, left, right, leg_l, leg_r


def build():
    times = timing()
    rig = json.loads(RIG.read_text())
    clips = {a["name"]: a for a in rig["animations"]}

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

    def steps(name, stride, span, *keys):
        add(name, *keys)
        clips[name]["stride_m"] = stride
        for side, offset in (("l", 0), ("r", 16)):
            contact = span - int(side == "r")
            points = []
            for i in range(33):
                tick = (i - offset) % 32
                phase = tick / contact
                if tick > contact:
                    u = (tick - contact) / (32 - contact)
                    phase = 1 - u * u * (3 - 2 * u)
                # ArtRig already reverses phase while moving backwards.
                x = (.5 - phase) * stride * contact / 32
                points.append([i / 32, round(x, 6), 0, round(7 - 14 * phase, 2)])
            clips[name]["tracks"].append(dict(target="leg_" + side, keys=points))

    rest = pose()
    fold = pose((.047, -.014, -8), (.086, -.03, -19), (-.254, .144, 57), (-.189, -.17, -49))
    hunch = pose((.078, .031, 15), (.092, .053, 33), (-.194, .18, 68), (-.264, -.117, -56))
    start = pose((-.036, .01, 4), (-.044, .014, -6), (-.238, -.081, -23), (-.261, .029, 19))
    open_left = pose((-.081, -.026, -12), (-.143, -.038, -24),
                     (-.176, -.343, -74), (-.286, .151, 34))
    full = pose((-.069, .017, 8), (-.109, .023, 11), (-.218, -.35, -77), (-.216, .34, 81))
    cry = pose((.139, 0, 2), (.213, .014, 4), (.086, -.235, -46), (.1, .201, 49))
    spent = pose((.091, -.014, -9), (.128, -.041, -17), (-.095, -.146, -37), (-.048, .17, 26))
    recoil = pose((-.126, .04, 29), (-.209, .047, 68), (-.254, -.201, -62),
                  (-.174, .196, 66), (.16, -.127, -44), (-.16, .039, 39))
    down = pose((.177, -.022, -13), (.331, -.056, -45), (-.266, -.203, -63),
                (-.449, .176, 113), (-.232, 0, 161), (-.306, .06, 188))
    back = pose((-.052, .044, 15), (-.381, .052, 89), (-.472, -.202, -116),
                (-.219, .216, 73), (.213, -.052, -16), (.21, .078, 29))
    add("idle", (0, pose(head=(.014, .01, 5))), (.18, pose((.012, .008, 2), (.023, -.01, -8))),
        (.45, pose(head=(.015, 0, -3))), (.83, pose(head=(.004, .011, 7))))
    clips["idle"]["mode"] = "gait"
    add("idle_b", (0, rest), (.29, hunch), (.37, start), (.55, fold), (1, rest))
    add("sleep", (0, fold), (.48, hunch), (.76, pose((.04, 0, 3), (.07, .018, 6),
        (-.202, .18, 62), (-.245, -.139, -53))))
    add("wake", (0, fold), (.22, hunch), (.49, open_left), (.71, start), (1, rest))
    add("notice", (0, rest), (.17, pose(head=(.032, -.041, -52))), (.55, fold), (1, rest))
    add("search", (0, fold), (.34, start), (.69, hunch))
    add("chase", (0, pose(head=(.031, -.028, -7))), (.57, pose(head=(.053, .02, 11))))
    steps("walk", 1.235, 13, (0, fold), (.28, start), (.56, hunch), (.83, rest))
    steps("run", 2.66, 6, (0, hunch), (.26, spent), (.53, fold), (.77, start))
    steps("retreat", 1.42, 12, (0, start), (.26, fold), (.52, open_left), (.77, hunch))
    steps("climb", .82, 16, (0, open_left), (.31, fold), (.54, spent), (.82, hunch))
    # The first portion of the special is the standalone breath stretched to the actual wind-up.
    inhale = [(0, rest), (.21, fold), (.41, start), (.65, open_left), (.86, full)]
    add("breath", *inhale, (1, cry))
    add("special", *((round(.6 * t, 5), p) for t, p in inhale), (.6, cry), (.72, spent),
        (.84, hunch), (1, rest), strike=.6)
    add("attack", (0, rest), (.29, hunch),
        (.44, pose((.106, .014, 4), (.154, .026, 9), (-.128, -.162, -56), (.123, -.136, -27))),
        (.58, spent), (.77, fold), (1, rest), strike=.44)
    add("attack_b", (0, rest), (.29, fold), (.46, open_left),
        (.61, pose((.126, .014, -8), (.182, -.036, -16), (.144, .067, 18), (-.268, .176, 76))),
        (.79, hunch), (1, rest), strike=.61)
    add("door", (0, rest), (.36, start), (.51, cry), (.69, open_left), (1, rest), strike=.51)
    add("miss", (0, cry), (.24, spent), (.55, fold), (.86, start), (1, rest))
    add("stagger", (0, rest), (.21, recoil), (.56, start), (.81, fold), (1, rest))
    add("stagger_back", (0, rest), (.28, spent), (.49, hunch), (.7, fold), (1, rest))
    add("knocked_down", (0, rest), (.25, recoil), (.64, back), (.87, down), (1, back))
    add("rise", (0, back), (.23, recoil), (.59, hunch), (.77, start), (1, rest))
    add("dead", (0, rest), (.19, hunch), (.43, spent), (.74, down), (.9,
        pose((.15, -.02, -10), (.29, -.049, -36), (-.24, -.167, -59), (-.42, .151, 105),
             (-.21, 0, 149), (-.281, .06, 184))), (1, down))
    add("dead_back", (0, rest), (.16, recoil), (.47, full), (.84, back), (1, back))
    add("dead_blast", (0, rest), (.14, full), (.34, recoil), (.62, down), (.86, back),
        (1, pose((-.141, .021, 54), (-.36, -.04, 132), (-.331, -.21, -71), (-.228, .299, 67),
                 (.284, -.081, -35), (.296, .07, 69))))
    clips["crawl"]["seconds"] = times["crawl"][1]
    rig["animations"] = [clips[k] for k in times]
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    build()
