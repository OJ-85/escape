"""Always a step away from falling. Catch the weight late on the right side."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RIG = ROOT / "content/rigs/sprinter.json"
JOINTS = ("torso", "head", "hand_l", "hand_r", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def pose(chest=ZERO, head=ZERO, left=ZERO, right=ZERO, back=ZERO, front=ZERO):
    return chest, head, left, right, back, front


def build():
    with (ROOT / "docs/art/clips.csv").open() as source:
        timing = {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-17"}
    rig = json.loads(RIG.read_text())
    clips = {a["name"]: a for a in rig["animations"]}

    def add(name, *keys, strike=0):
        kind, seconds = timing[name]
        mode = {"gait": "gait", "loop": "stance", "hold": "hold"}.get(kind, "action")
        tracks = []
        for i, part in enumerate(JOINTS):
            if any(frame[i] != ZERO for _, frame in keys):
                tracks.append(dict(target=part, keys=[[t, *frame[i]] for t, frame in keys]))
        clip = dict(name=name, seconds=seconds, mode=mode, tracks=tracks)
        if strike:
            clip["strike"] = strike
        clips[name] = clip
        return clip

    def cycle(name, *keys):
        return add(name, *keys, (1, keys[0][1]))

    def gait(name, stride, span, *keys):
        clip = cycle(name, *keys)
        clip["stride_m"] = stride
        # The trailing boot leaves the ground before the other touches down.
        for side, offset in (("l", 0), ("r", 16)):
            contact = span if side == "l" else span - 1
            points = []
            for i in range(33):
                tick = (i - offset) % 32
                phase = tick / contact
                if tick > contact:
                    swing = (tick - contact) / (32 - contact)
                    phase = 1 - swing * swing * (3 - 2 * swing)
                x = (.5 - phase) * stride * contact / 32
                points.append([i / 32, round(x, 6), 0, round(7 - 17 * phase, 2)])
            clip["tracks"].append(dict(target="leg_" + side, keys=points))

    rest = pose()
    draw = pose((-.08, -.04, -17), (-.069, -.025, 11), (-.27, -.07, -71), (-.38, .11, 64))
    drop = pose((.128, .008, 8), (.2, .003, 5), (-.303, -.114, -58), (-.266, .124, 54))
    fold = pose((.086, -.03, -19), (.169, -.069, -41), (-.19, .035, 18), (-.083, -.074, -41))
    catch = pose((.121, -.014, -8), (.178, -.058, -11), (.13, .073, 14), (-.387, .12, 72))
    swing = pose((.148, .04, 12), (.21, .033, 14), (-.46, -.127, -75), (.137, -.13, -14))
    brace = pose((-.09, .069, 36), (-.135, .12, 61), (-.36, -.06, -56), (-.251, .211, 52),
                 (.27, -.105, -36), (-.163, .136, 49))
    tuck = pose((.133, -.021, -24), (.19, -.04, -13), (-.314, -.018, -63), (-.167, .118, 45),
                (-.27, .017, 129), (-.222, .088, 161))
    spread = pose((-.048, .033, 29), (-.32, .114, 95), (-.48, .073, 107), (-.242, .203, 62),
                  (.177, -.104, -29), (.31, .06, 55))
    flat = pose((.168, -.02, -14), (.335, -.065, -53), (-.22, -.181, -63), (-.514, .07, 103),
                (-.211, .038, 167), (-.287, .031, 161))

    # Chase is added to the distance-driven run by ArtRig. Only retract the arms
    # here, or each stride would get a second set of foot offsets.
    chase = cycle("chase", (0, pose(head=(.027, 0, 8), left=(-.37, -.014, -26), right=(-.29, .054, 43))),
          (.4, pose(head=(.038, .015, -11), left=(-.31, -.088, -31), right=(-.41, .02, 39))),
          (.68, pose(head=(.018, -.01, -8), left=(-.25, -.04, -17), right=(-.33, .09, 16))))
    chase["mode"] = "stance"
    gait("run", 2.8, 6,
         (0, pose((.09, -.016, 14), (.15, 0, 4), (-.237, -.118, -51), (.056, .038, 39))),
         (.126, pose((.15, -.03, 9), (.216, -.047, -2), (-.292, -.093, -69), (.122, -.06, 17))),
         (.26, pose((.06, -.021, 0), (.126, -.051, -8), (-.13, -.102, -45), (.041, .093, 23))),
         (.44, pose((.088, .017, -9), (.137, .031, 11), (.047, -.044, -15), (-.227, .101, 48))),
         (.65, pose((.165, .042, -17), (.236, .026, 6), (.118, .096, -6), (-.292, .09, 73))),
         (.765, pose((.077, .012, -4), (.154, .026, -7), (.022, -.038, -9), (-.162, .027, 39))))
    gait("walk", 1.3, 13, (0, draw), (.22, drop), (.41, rest), (.65, fold), (.76, drop))
    gait("climb", .87, 16, (0, catch), (.22, fold), (.47, swing), (.79, drop))
    add("skid", (0, drop), (.24, swing), (.54, brace), (.76, draw), (1, rest))
    add("vault", (0, rest), (.19, draw), (.36, catch), (.55, tuck), (.81, drop), (1, rest))
    add("window", (0, rest), (.22, fold), (.41, tuck), (.69, flat), (.86, catch), (1, rest))
    # The leap is an alternate picture, with no change to the hitbox or wind-up.
    add("leap", (0, rest), (.19, draw), (.41, tuck), (.56, swing), (.75, drop), (1, rest),
        strike=.56)
    add("attack", (0, rest), (.24, draw), (.44, swing), (.6, drop), (.81, brace), (1, rest),
        strike=.44)
    add("attack_b", (0, rest), (.32, draw), (.52, catch), (.69, tuck), (1, rest), strike=.52)
    add("miss", (0, drop), (.26, fold), (.61, brace), (.84, draw), (1, rest))
    add("door", (0, rest), (.33, brace), (.5, swing), (.62, draw), (.82, drop), (1, rest),
        strike=.5)
    add("idle_b", (0, rest), (.32, fold), (.39, draw), (.477, drop), (.58, fold), (1, rest))
    add("notice", (0, rest), (.18, pose(head=(.027, -.09, -53))), (.57, fold), (1, rest))
    add("wake", (0, fold), (.39, drop), (.54, catch), (.78, draw), (1, rest))
    add("stagger", (0, rest), (.21, brace), (.47, draw), (.76, drop), (1, rest))
    add("stagger_back", (0, rest), (.23, fold), (.39, drop), (.63, catch), (1, rest))
    add("knocked_down", (0, rest), (.24, brace), (.62, spread), (.84, flat), (1, spread))
    add("rise", (0, spread), (.32, brace), (.61, catch), (.84, fold), (1, rest))
    add("dead", (0, rest), (.16, drop), (.37, catch), (.63, flat), (.81, tuck), (1, flat))
    add("dead_back", (0, rest), (.17, draw), (.45, brace), (.77, spread), (1, spread))
    add("dead_blast", (0, rest), (.2, brace), (.54, flat), (.86, spread), (1, spread))
    cycle("feed", (0, fold), (.19, catch), (.52, drop), (.72, swing), (.84, drop))
    cycle("burn", (0, brace), (.23, fold), (.47, draw), (.78, swing))
    cycle("arm_lost", (0, pose((.076, .028, 12), (.101, .007, 6), (-.54, -.08, -104))),
          (.43, pose((.122, 0, -6), (.143, .01, 11), (-.62, -.17, -83), (-.174, .169, 57))),
          (.74, pose((.105, .02, 4), (.14, .065, 9), (-.49, -.201, -77), (.094, -.12, 14))))
    for name in ("idle", "sleep", "crawl"):
        clips[name]["seconds"] = timing[name][1]
    if set(clips) != set(timing):
        raise ValueError(set(clips) ^ set(timing))
    rig["animations"] = [clips[k] for k in timing]
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    build()
