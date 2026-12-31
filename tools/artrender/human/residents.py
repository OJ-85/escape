"""ART-23. Offsets in metres and degrees on the shared six moving joints."""

import csv
import json

from tracks import ROOT, RIG, JOINTS, ZERO, pose


def timing():
    with (ROOT / "docs/art/clips.csv").open() as source:
        return {r[1]: (r[3], float(r[4])) for r in csv.reader(source) if r[2] == "ART-23"}


def build():
    times = timing()
    rig = json.loads(RIG.read_text())
    clips = {a["name"]: a for a in rig["animations"]}

    def add(key, *frames, stride=0):
        mode, seconds = times[key]
        kind = {"loop": "stance", "gait": "gait"}.get(mode, "action")
        timespan = (
            [0, 0.17, 0.41, 0.64, 0.86, 1] if kind == "action" else [0, 0.16, 0.37, 0.57, 0.72, 0.91]
        )
        assert len(frames) == len(timespan)
        tracks = []
        for i, joint in enumerate(JOINTS):
            if all(frame[i] == ZERO for frame in frames):
                continue
            keys = [[t, *frame[i]] for t, frame in zip(timespan, frames, strict=True)]
            if kind != "action":
                keys.append([1, *frames[0][i]])
            tracks.append(dict(target=joint, keys=keys))
        row = dict(name=key, seconds=seconds, mode=kind, tracks=tracks)
        if stride:
            row["stride_m"] = stride
            for side, start in (("l", 0), ("r", 16)):
                points = []
                contact = 14 - int(side == "r")
                for i in range(33):
                    tick = (i - start) % 32
                    phase = tick / contact
                    if tick > contact:
                        u = (tick - contact) / (32 - contact)
                        phase = 1 - u * u * (3 - 2 * u)
                    points.append(
                        [
                            i / 32,
                            round((0.5 - phase) * stride * contact / 32, 6),
                            0,
                            round(10 - 20 * phase, 1),
                        ]
                    )
                tracks.append(dict(target="leg_" + side, keys=points))
        clips[key] = row

    rest = pose()
    glance = pose((0.01, 0.003, 4), (0.02, 0.02, 22), (-0.052, -0.014, -4), (-0.013, 0.064, 17))
    glance_l = pose(
        (-0.004, -0.02, -7), (-0.012, -0.041, -42), (-0.061, -0.12, -26), (-0.095, -0.018, -11)
    )
    down = pose((0.039, 0.014, 5), (0.101, 0.008, 2), (-0.034, 0.046, 21), (-0.039, -0.053, -11))
    back = pose((-0.027, 0.011, -5), (-0.051, -0.015, -13), (-0.081, -0.033, -21), (-0.101, 0.031, 8))
    open_l = pose((0.053, -0.01, -16), (0.071, -0.034, -7), (0.078, -0.162, -49), (-0.12, -0.061, -25))
    open_r = pose((0.019, 0.025, 12), (0.04, 0.023, 7), (-0.138, 0.077, 12), (0.08, 0.174, 48))
    point = pose((0.097, 0.03, 25), (0.108, 0.025, -5), (-0.096, 0.092, 22), (0.19, -0.141, -31))
    wide = pose((-0.033, -0.027, -7), (-0.045, -0.02, -24), (-0.119, -0.293, -70), (0.028, 0.253, 57))
    curl = pose((-0.01, 0.003, 5), (0.041, 0.004, 4), (-0.166, 0.12, 37), (-0.2, -0.127, -61))
    clasp = pose((0.014, 0.004, 4), (0.063, 0.006, 3), (-0.032, 0.121, 36), (-0.046, -0.139, -33))
    reach = pose((0.043, -0.021, -9), (0.076, -0.023, -8), (0.116, 0.077, 10), (0.102, -0.062, -8))
    add("talk", rest, open_l, down, open_r, clasp, glance)
    add("talk_heated", back, point, open_l, wide, point, down)
    add("listen", back, glance, down, glance, rest, glance_l)
    add("nod", rest, back, down, glance, down, rest)
    add("shake_head", rest, glance_l, glance, glance_l, glance, rest)
    add("hand_over", rest, curl, clasp, reach, down, rest)
    add("wave", rest, open_l, wide, open_l, glance_l, rest)
    add("beckon", rest, point, curl, open_r, clasp, rest)

    def sit(a, floor=False):
        feet = (
            ((0.365, -0.043, 15), (0.39, 0.02, -21))
            if floor
            else ((0.183, -0.011, 9), (0.261, 0.002, -7))
        )
        return pose((a[0][0] - 0.098, a[0][1], a[0][2]), (a[1][0] - 0.084, *a[1][1:]), *a[2:4], *feet)

    add("sit", *[sit(a) for a in (glance, rest, back, curl, down, clasp)])
    add("sit_floor", *[sit(a, True) for a in (down, glance_l, curl, clasp, back, rest)])
    add("sit_talk", *[sit(a) for a in (rest, open_r, curl, point, open_l, glance)])

    def sleep(x, roll):
        return pose(
            (0.111 + x, 0, roll),
            (0.349 + x, 0.03, roll + 38),
            (-0.113, 0.165, 82),
            (-0.206, -0.064, -55),
            (-0.288, 0.018, -173),
            (-0.257, 0.082, 160),
        )

    add(
        "sleep",
        *[sleep(x, r) for x, r in [(0, 2), (0.011, 4), (0.023, 6), (0.009, 3), (-0.005, 0), (-0.002, 1)]]
    )
    slouch = pose(
        (-0.092, 0.075, 19),
        (-0.133, 0.096, 24),
        (-0.316, 0.064, -116),
        (-0.145, -0.079, -28),
        (0.18, 0.002, 21),
    )
    add("lean", slouch, sit(glance), slouch, back, glance, back)
    strike = pose((0.122, 0.023, 11), (0.171, 0.011, -8), (0.022, 0.035, 26), (0.143, -0.081, -4))
    wind = pose((-0.052, -0.026, -14), (-0.008, -0.01, 6), (0.059, 0.086, 26), (-0.354, 0.165, 128))
    scrape = pose((0.079, -0.027, -8), (0.109, -0.041, -16), (0.035, 0.07, 17), (0.002, -0.265, -51))
    write = pose((0.046, -0.02, -6), (0.087, -0.044, -15), (0.011, 0.013, 17), (-0.032, -0.19, -27))
    mark = pose((0.06, 0.01, 8), (0.121, 0.014, 16), (0.002, 0.003, 8), (0.023, -0.067, 2))
    tap = pose((0.048, 0.003, 3), (0.098, -0.008, -8), (0.021, 0.017, 21), (-0.033, -0.106, -25))
    add("work_bench", write, scrape, reach, tap, mark, clasp)
    add("hammer", mark, wind, back, strike, tap, mark)
    add("weld", clasp, write, scrape, reach, mark, tap)
    add("cook", curl, write, reach, mark, open_r, clasp)
    add("sweep", open_l, scrape, clasp, open_r, point, reach)
    carry = pose((-0.042, 0, 2), (-0.033, 0, 6), (0.05, -0.055, 12), (0.039, 0.042, -8))
    add("carry", carry, down, carry, glance, carry, back, stride=1.28)
    add("push", reach, strike, reach, mark, reach, down, stride=1.47)

    def kneel(a):
        return pose(*a[:4], (-0.168, -0.016, -145), (0.124, 0.041, 28))

    add("tend", *[kneel(a) for a in (down, write, mark, reach, scrape, clasp)])
    add("wounded", *[sit(a, True) for a in (curl, down, curl, glance_l, curl, clasp)])
    add("write", write, tap, mark, write, scrape, tap)
    ear = pose((0.007, 0.006, 11), (0.022, 0.031, 17), (-0.134, 0.009, 33), (-0.231, -0.028, 141))
    add("radio", ear, glance, ear, clasp, glance_l, curl)
    add("warm_hands", clasp, curl, clasp, reach, down, reach)
    add("fish", clasp, glance, clasp, reach, point, reach)
    add("dig", wind, open_r, strike, scrape, clasp, back)
    add("pray", *[kneel(a) for a in (curl, clasp, down, clasp, curl, back)])
    cover = pose((0.092, 0.007, 7), (0.117, -0.004, 11), (-0.193, 0.081, 79), (-0.189, -0.106, -82))
    add("grieve", cover, curl, down, back, curl, cover)
    add("cower", *[kneel(a) for a in (cover, curl, cover, glance_l, cover, down)])
    add("guard", glance_l, back, rest, glance, open_r, rest)
    add("steer", reach, mark, point, reach, open_l, write)
    add("knock", rest, wind, strike, back, point, rest)
    add("climb", open_l, reach, point, open_r, down, reach, stride=0.89)
    add("vault", rest, down, reach, kneel(strike), back, rest)
    add("zip", wide, reach, back, glance_l, reach, open_r)
    assert times.keys() <= clips.keys()
    rig["animations"] = list(clips.values())
    RIG.write_text(json.dumps(rig, sort_keys=True, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    build()
