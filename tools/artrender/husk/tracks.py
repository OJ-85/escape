"""Fit the slower and contextual motions to the original Husk joints."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PARTS = ("hand_r", "hand_l", "torso", "head", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def pose(r=ZERO, l=ZERO, body=ZERO, head=ZERO, left=ZERO, right=ZERO):
    return r, l, body, head, left, right


def dye(sheet, cloth, trim, puppet=None):
    row = dict(sheet=sheet, cool=sheet == "coat", fabric=cloth, trim=trim)
    if puppet is not None:
        row["puppet"] = puppet
    return row


def update():
    path = ROOT / "content/rigs/husk.json"
    data = json.loads(path.read_text())
    looks = data["looks"]
    looks["sets"][0]["looks"] = ["", "gown", "flannel", "coat", "worker", "dress", "mill", "river"]
    looks["dyes"] = {
        "gown": dye("", "#7b897c", "#405852"),
        "flannel": dye("", "#624037", "#363030"),
        "worker": dye("coat", "#827647", "#b3b29c"),
        "dress": dye("", "#726471", "#aa9087"),
        "mill": dye("", "#465645", "#9d9582", "flannel"),
        "river": dye("coat", "#33454f", "#906f47", "gown"),
        "denim": dye("coat", "#405a72", "#364552"),
        "bare": dye("coat", "#897f6a", "#604d44"),
    }
    # Blue trousers share the unnamed leg sheet. Reserve the coat for sleeved torsos.
    for leg in ("denim", "bare"):
        looks["dyes"][leg]["sheet"] = ""
    with (ROOT / "docs/art/clips.csv").open() as source:
        timing = {row[1]: (row[3], float(row[4])) for row in csv.reader(source)
                  if row[2:3] == ["ART-16"]}
    clips = {c["name"]: c for c in data["animations"]}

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
            entry["strike"] = .47
        clips[name] = entry
        return entry

    def cycle(name, first, *poses):
        frames = [first, *poses, first]
        return add(name, *((round(i / (len(frames) - 1), 4), p) for i, p in enumerate(frames)))

    rest = pose()
    hook = pose((.098, -.129, -50), (-.259, -.14, -43), (.044, -.008, -18), (.085, -.05, -27))
    left = pose((-.291, .084, 72), (.123, .129, 41), (.064, .052, 17), (.11, .047, 23))
    clutch = pose((.109, -.083, -31), (.108, .077, 29), (.117, 0, 0), (.115, 0, -6))
    tug = pose((-.136, -.063, -67), (-.189, .05, 54), (.043, 0, 4), (.083, .027, 31))
    droop = pose((-.27, .071, 83), (-.22, -.085, -90), (.027, .036, -11), (.068, .04, 25))
    bow = pose((-.135, .097, 56), (-.137, -.13, -71), (.11, -.03, 12), (.195, -.03, -19))
    rear = pose((-.146, .122, 72), (-.3, -.12, -79), (-.08, .02, -19), (-.206, .1, -48))
    flat = pose((-.38, .083, 97), (-.351, -.125, -94), (-.11, 0, -13),
                (-.395, .038, -68), (.066, -.01, -8), (.074, .008, 12))
    twist = pose((-.26, .24, 101), (-.35, -.11, -86), (-.089, -.046, -37),
                 (-.37, .007, -81), (.042, -.04, -17), (.084, -.027, -5))
    add("idle_b", (0, rest), (.26, droop), (.4, tug), (.54, hook), (.59, tug), (1, rest))
    add("wake", (0, bow), (.29, tug), (.61, rear), (.8, hook), (1, rest))
    add("notice", (0, droop), (.22, pose(head=(.042, -.091, -49))), (.67, hook), (1, rest))
    add("attack_b", (0, rest), (.29, rear), (.47, left), (.61, tug), (.82, bow), (1, droop))
    add("door", (0, rest), (.28, rear), (.47, clutch), (.58, bow), (.72, tug), (1, rest))
    add("miss", (0, clutch), (.41, bow), (.65, hook), (1, droop))
    add("stagger_back", (0, rest), (.31, hook), (.63, bow), (1, rest))
    add("knocked_down", (0, rest), (.2, rear), (.63, flat), (.83, twist), (1, flat))
    add("rise", (0, flat), (.35, twist), (.58, left), (.73, bow), (1, droop))
    add("dead_back", (0, rest), (.19, hook), (.4, rear), (.84, twist), (1, flat))
    add("dead_blast", (0, rest), (.18, rear), (.54, twist), (.78, flat), (1, twist))
    cycle("feed", bow, clutch, tug, bow, left, tug)
    add("window", (0, rest), (.29, clutch), (.41, left), (.62, bow), (.8, hook), (1, droop))
    loose = pose((-.37, .03, 112), (.082, .063, 24), (.014, .03, 18), (.034, .074, 42))
    cycle("arm_lost", loose, pose((-.32, .103, 95), (-.023, -.062, -29),
          (.007, -.01, 4), (.073, .021, 8)), loose, left)
    cycle("burn", rear, left, bow, hook)
    cycle("reach", left, clutch, tug, hook, clutch, bow)
    cycle("search", droop, hook, bow, left, tug)
    cycle("sleep", bow, pose((-.125, .11, 49), (-.15, -.123, -65),
                             (.082, -.01, 8), (.172, -.008, -9)))
    # Place the leading hand first. The foot spends longer planted on one side.
    for name, stride, count in (("shamble", .49, 19), ("climb", .84, 16)):
        entry = cycle(name, left, droop, hook,
                      bow if name != "climb" else clutch)
        entry["stride_m"] = stride
        for sign, target in [(-1, "leg_l"), (1, "leg_r")]:
            span = count if sign < 0 else 32 - count
            keys = []
            for i in range(33):
                at = (i if sign < 0 else i - count) % 32
                u = min(1, at / span)
                if at > span:
                    swing = (at - span) / (32 - span)
                    u -= swing * swing * (3 - 2 * swing)
                x = (.5 - u) * span * stride / 32
                keys.append([i / 32, round(x, 5), .018 * sign, round(sign * (12 + 13 * u), 2)])
            entry["tracks"].append(dict(target=target, keys=keys))
    # The hands pull. Each boot rolls inward after the opposite elbow digs in.
    def drag(side):
        return pose((-.06 - .16 * side, .044 * side, 22 * side),
                    (-.06 + .16 * side, .044 * side, 22 * side),
                    (-.035, .024 * side, 9 * side), (.084, .019 * side, -14 * side),
                    (-.25 - .022 * side, -.011 * side, 181 - 9 * side),
                    (-.25 + .022 * side, .011 * side, 182 - 8 * side))

    pull = pose((-.157, .08, 31), (-.112, -.06, -29), (-.087, 0, 0), (.057, 0, 0),
                (-.26, -.022, 176), (-.26, .022, 184))
    cycle("crawl", drag(1), pull, drag(-1), pull)["stride_m"] = .42
    data["gaits"] = [g for g in data["gaits"] if g["animation"] != "shamble"]
    data["gaits"].insert(1, dict(animation="shamble", speed_mps=.47))
    if set(clips) != set(timing):
        raise ValueError(set(clips) ^ set(timing))
    data["animations"] = list(clips.values())
    path.write_text(json.dumps(data, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    update()
