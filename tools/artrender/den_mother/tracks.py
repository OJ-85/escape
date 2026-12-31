"""The Mother pulls the weight of the nest along behind her."""

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
RIG = ROOT / "content/rigs/den_mother.json"
JOINTS = ("torso", "head", "hand_l", "hand_r", "leg_l", "leg_r")
ZERO = (0, 0, 0)


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-20"}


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

                x = (.5 - phase) * stride * contact / 32
                points.append([i / 32, round(x, 6), 0, round(7 - 14 * phase, 2)])
            clips[name]["tracks"].append(dict(target="leg_" + side, keys=points))

    rest = pose()
    lock = pose((-.106, .036, -7), (-.183, .041, 18), (-.443, .184, 37), (-.288, -.137, -29))
    drag = pose((-.126, -.051, -12), (-.035, -.108, -26), (-.681, -.174, -68), (.143, .05, 12))
    haul = pose((.112, .046, 13), (.206, .15, 25), (.127, -.073, -19), (-.56, .131, 57))
    listen = pose((-.02, .014, -4), (.136, -.083, -59), (-.21, .044, 18), (-.24, -.1, -24))
    open_left = pose((-.069, -.052, -16), (-.18, -.092, -31), (-.472, -.616, -73), (-.21, .116, 22))
    bare = pose((-.044, 0, 3), (-.103, .062, 38), (-.28, -.563, -61), (-.39, .595, 74))
    ram = pose((.213, -.013, -5), (.31, -.027, -3), (-.642, -.18, -55), (-.593, .206, 67))
    brace = pose((-.182, .034, 12), (-.277, .092, 47), (-.164, -.272, -41), (-.247, .414, 44))
    smash = pose((.221, .021, 1), (.245, .081, 15), (.184, .21, 21), (.208, -.17, -32))
    hook = pose((.193, -.026, -4), (.214, -.077, -18), (.193, .067, 22), (-.382, .413, 56))
    flat = pose((-.148, .06, -16), (.014, -.199, -74), (-.763, -.47, -119), (-.643, .385, 88),
                (-.28, .01, 142), (-.34, .18, 199))
    husk = pose((-.206, .108, -25), (-.318, -.349, -108), (-.846, -.385, -131),
                (-.82, .33, 99), (-.287, -.013, 154), (-.376, .166, 193))
    roll = pose((-.162, -.016, 24), (-.365, .285, 123), (-.52, -.414, -127),
                (-.764, .338, 83), (.15, .043, 38), (.143, .066, 42))
    add("idle", (0, rest), (.35, pose((-.017, 0, -2), (.017, -.014, -6))),
        (.74, pose((.012, .008, 1), (.02, .025, 9))))
    clips["idle"]["mode"] = "gait"
    add("idle_b", (0, rest), (.29, listen), (.48, drag), (.56, lock), (.76, listen), (1, rest))
    add("sleep", (0, lock), (.44, pose((-.079, .02, -3), (-.169, .035, 11),
        (-.414, .172, 32), (-.253, -.124, -22))), (.79, pose((-.112, .039, -8), (-.19, .044, 21), (-.45, .186, 39), (-.296, -.144, -31))))
    add("wake", (0, lock), (.26, listen), (.45, open_left), (.74, bare), (1, rest))
    add("intro", (0, lock), (.23, listen), (.45, drag), (.6, open_left), (.72, bare),
        (.84, ram), (.91, haul), (1, rest))
    add("notice", (0, rest), (.25, pose(head=(.053, -.094, -53))), (.67, listen), (1, rest))
    add("search", (0, listen), (.27, drag), (.64, haul), (.81, lock))
    add("chase", (0, pose(head=(.087, 0, -10))), (.57, pose(head=(.115, .018, 16))))
    steps("walk", 1.98, 14, (0, drag), (.29, lock), (.61, haul), (.89, listen))
    steps("run", 3.12, 9, (0, drag), (.23, ram), (.58, haul), (.84, lock))
    steps("special", 3.84, 8, (0, ram), (.29, drag), (.58, ram), (.83, haul))
    add("charge_ready", (0, rest), (.24, lock), (.78, brace), (.97, smash), (1, ram), strike=.97)
    add("attack", (0, rest), (.31, drag), (.44, smash), (.61, haul), (.82, lock), (1, rest),
        strike=.44)
    add("attack_b", (0, rest), (.36, open_left), (.57, hook), (.72, drag), (1, rest), strike=.57)
    add("smash_breaker", (0, rest), (.31, open_left), (.5, bare), (.64, smash),
        (.74, brace), (.93, lock), (1, rest), strike=.64)
    add("door", (0, rest), (.37, brace), (.53, smash), (.63, drag), (.84, lock), (1, rest),
        strike=.53)
    add("miss", (0, smash), (.29, haul), (.66, drag), (1, rest))
    add("stagger", (0, rest), (.22, brace), (.64, lock), (1, rest))
    add("stagger_back", (0, rest), (.26, ram), (.69, drag), (1, rest))
    add("wall_hit", (0, ram), (.14, smash), (.28, brace), (.54, open_left), (.8, bare), (1, rest))
    add("dazed", (0, brace), (.28, listen), (.54, bare), (.81, lock))
    add("split", (0, bare), (.31, open_left), (.53, bare), (.76, brace))
    add("knocked_down", (0, rest), (.27, brace), (.68, flat), (1, roll))
    add("rise", (0, roll), (.23, flat), (.57, drag), (.87, lock), (1, rest))
    add("tear_wiring", (0, rest), (.23, hook), (.42, drag), (.68, smash), (.77, brace),
        (.91, bare), (1, rest))
    add("brood_call", (0, rest), (.35, lock), (.58, open_left), (.77, bare), (1, rest))
    add("brood_birth", (0, lock), (.28, drag), (.48, open_left), (.74, bare), (1, rest))
    add("dead", (0, rest), (.24, haul), (.61, flat), (1, husk))
    add("dead_back", (0, rest), (.22, brace), (.55, bare), (.81, roll), (1, roll))
    add("dead_blast", (0, rest), (.17, ram), (.42, brace), (.62, roll), (1, flat))
    add("death_scene", (0, rest), (.08, brace), (.23, bare), (.36, drag), (.43, hook),
        (.51, lock), (.61, flat), (.69, roll), (.82, flat), (.93, husk), (1, husk))
    rig["animations"] = [clips[k] for k in times]
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    build()
