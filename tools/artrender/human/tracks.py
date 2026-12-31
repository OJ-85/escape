"""Human fighters watch their lanes, keep both feet under them and protect the weapon."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RIG = ROOT / "content/rigs/human.json"
JOINTS = ("torso", "head", "hand_l", "hand_r", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-21"}


def pose(chest=ZERO, head=ZERO, left=ZERO, right=ZERO, leg_l=ZERO, leg_r=ZERO):
    return chest, head, left, right, leg_l, leg_r


def build():
    times = timing()
    rig = json.loads(RIG.read_text())
    clips = {a["name"]: a for a in rig["animations"]}

    def add(name, *keys, strike=0):
        mode, seconds = times[name]
        kind = {"hold": "hold", "gait": "gait", "loop": "stance"}.get(mode, "action")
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

                x = (.5 - phase) * stride * contact / 32
                points.append([i / 32, round(x, 6), 0, round(7 - 14 * phase, 2)])
            clips[name]["tracks"].append(dict(target="leg_" + side, keys=points))

    rest = pose()
    low = pose((.01, 0, -6), (.023, -.006, -8), (-.145, .051, 14), (-.079, 0, 27))
    guard = pose((.03, .014, -12), (.067, -.026, -4), (.009, .094, 32), (-.119, -.106, -22))
    left = pose((0, -.024, -9), (.032, -.038, -52), (-.119, -.024, -25), (-.078, .019, 37))
    right = pose((.005, .012, 8), (.024, .061, 44), (-.092, .021, 31), (-.114, .008, 24))
    step = pose((.027, -.015, 6), (.048, 0, -6), (-.207, -.092, -31), (.028, .009, -10))
    other = pose((.016, .02, -8), (.034, -.007, 10), (.045, .023, 9), (-.206, .072, 32))
    sprint = pose((.079, .02, -13), (.116, -.03, 7), (.049, .064, 14), (-.327, .116, 56))
    pump = pose((.091, -.014, 11), (.124, .041, 16), (-.352, -.107, -48), (.06, -.036, -14))
    tuck = pose((.06, 0, -7), (.119, -.021, -11), (-.043, .065, 31), (-.114, .03, 27))
    down = pose((.042, .023, 4), (.097, .019, 9), (-.069, .11, 12), (-.146, .045, 38))
    lean = pose((.046, -.108, -5), (.08, -.156, -14), (.03, .032, 22), (.007, -.04, 5))
    add("idle", (0, rest), (.39, pose((.009, -.009, -2), (.023, -.009, -9), (-.02, .014, 7))),
        (.74, pose((-.008, .004, 2), (-.008, .019, 6), right=(-.03, .008, 9))))
    clips["idle"]["mode"] = "gait"
    add("idle_b", (0, rest), (.22, left), (.41, low), (.56, guard), (.78, right), (1, rest))
    steps("walk", 1.53, 14, (0, step), (.28, low), (.5, other), (.78, rest))
    steps("patrol", 1.32, 15, (0, low), (.24, left), (.55, guard), (.82, low), (.91, rest))
    steps("run", 2.82, 9, (0, pump), (.22, step), (.5, sprint), (.78, other))
    steps("flee", 3.04, 8, (0, sprint), (.25, guard), (.48, pump), (.71, right), (.89, step))
    steps("crouch_walk", 1.06, 14, (0, tuck), (.25, down), (.55, guard), (.74, low))
    add("crouch", (0, tuck), (.42, down), (.79, tuck), (.91, guard))
    aim = pose((.029, 0, -7), (.079, .007, 3), (.037, .215, 8), (.043, -.105, 7))
    long = pose((.042, 0, -11), (.073, .045, 1), (.061, .212, 19), (-.163, -.051, 11))
    for gun, ready, recoil in [("pistol", aim, .113), ("rifle", long, .074)]:
        breathe = pose((.019, -.014, -5), (.057, -.008, -2), (.026, .199, 6), (.021, -.107, 5))
        if gun == "rifle":
            breathe = pose((.037, -.008, -9), (.083, .034, -2), (.057, .216, 16), (-.159, -.045, 9))
        add("aim" if gun == "pistol" else "aim_long", (0, ready), (.61, breathe))
        lift = pose((.02, 0, 0), (.014, .01, 1), (.036, 0, 0), (.044, 0, 0))
        kick = pose((-.06, .013, 4), (-.041, -.01, -8), (-recoil, -.034, -8), (-recoil, -.019, -11))
        add("fire_"+gun, (0, rest), (.125, lift), (.34, kick), (.69, pose(head=(.02, 0, 3))), (1, rest), strike=.125)
        hip = pose((-.01, -.02, -8), (-.059, -.052, -28), (-.397, -.108, -91), (-.118, .02, -12))
        well = pose((0, .012, -14), (.028, .022, 19), (-.19, .32, 54), (-.17, .006, 6))
        rack = pose((.02, -.01, -4), (.042, .025, 9), (-.071, .252, 46), (-.129, -.054, -14))
        add("reload_"+gun, (0, rest), (.14, well), (.37, hip), (.58, well),
            (.72, rack if gun == "rifle" else guard), (.83, low), (1, ready))
    draw = pose((-.056, -.02, 31), (-.022, .039, -18), (-.022, .083, 18), (-.317, .116, 78))
    hit = pose((.106, .016, -13), (.123, -.026, -6), (-.24, -.077, -44), (.079, -.036, 19))
    past = pose((.077, -.017, -39), (.087, -.026, -21), (-.14, -.119, -19), (.013, -.16, -24))
    add("attack_light", (0, rest), (.29, draw), (.5, hit), (.62, past), (.84, guard), (1, rest), strike=.5)
    add("attack_heavy", (0, rest), (.21, guard), (.39, draw), (.56, hit), (.7, past), (.9, low), (1, rest), strike=.56)
    add("stab", (0, rest), (.28, guard), (.53, hit), (.64, tuck), (.85, guard), (1, rest), strike=.53)
    add("shove", (0, rest), (.23, guard), (.5, pose((.12, 0, -3), (.09, .013, 7),
        (.093, .015, 9), (.105, -.04, -9))), (.66, low), (1, rest), strike=.5)
    add("block", (0, guard), (.36, tuck), (.78, guard), (.91, low))
    add("cover_in", (0, rest), (.33, lean), (.72, down), (1, tuck))
    add("cover_peek", (0, tuck), (.39, lean), (.67, pose(head=(.04, -.12, -9))), (1, rest))
    signal = pose((0, 0, 3), (.019, -.053, -40), (-.32, -.51, -98), (-.084, .054, 17))
    add("signal", (0, rest), (.2, left), (.39, signal), (.57, left), (.69, signal), (.83, low), (1, rest))
    add("search", (0, low), (.26, left), (.48, guard), (.8, right))
    add("notice", (0, rest), (.21, left), (.42, guard), (.7, tuck), (1, rest))
    shake = pose((-.168, .083, 17), (-.246, .081, 37), (-.227, -.178, -66), (-.072, .181, 59))
    add("stagger", (0, rest), (.18, shake), (.46, right), (.78, guard), (1, rest))
    add("stagger_back", (0, rest), (.25, past), (.5, tuck), (.85, left), (1, rest))
    flat = pose((-.097, .016, 11), (-.349, .074, 161), (-.456, -.226, -113),
                (-.61, .167, 127), (.345, -.017, 12), (.276, .084, 35))
    prone = pose((.104, -.023, -24), (.336, -.034, -38), (.055, -.084, -31),
                 (-.363, .308, 93), (-.276, -.027, -163), (-.249, -.022, 160))
    add("knocked_down", (0, rest), (.26, shake), (.72, flat), (1, prone))
    add("rise", (0, prone), (.31, down), (.55, guard), (.84, left), (1, rest))
    add("dead", (0, rest), (.21, shake), (.43, guard), (.78, flat), (1, flat))
    add("dead_back", (0, rest), (.24, hit), (.52, down), (.86, prone), (1, prone))
    palms = pose((-.041, 0, 8), (.013, .028, 12), (-.237, -.413, -68), (-.218, .459, 80))
    wide = pose((-.03, 0, -4), (.041, -.016, -13), (-.196, -.443, -72), (-.239, .397, 61))
    add("surrender", (0, palms), (.46, wide), (.79, palms), (.9, wide))
    invoke = pose((-.048, -.016, -14), (-.116, .012, -23), (-.084, -.353, -47), (-.121, .32, 49))
    add("chant", (0, guard), (.29, invoke), (.54, wide), (.82, invoke))
    add("call", (0, rest), (.29, guard), (.56, invoke), (.72, palms), (.88, low), (1, rest))
    rig["animations"] = [clips[k] for k in times] + [v for k, v in clips.items() if k not in times]
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":"))+"\n")


if __name__ == "__main__":
    build()
