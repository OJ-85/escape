"""People at eye level, as dark shapes for the story pictures. Everybody has a build, clothes and a
way to stand of their own, chosen by a seed, and nobody has a face."""

import numpy as np

from . import noise
from .noise import smooth
from .shapes import box, ellipse, joined, polygon, segment

WAYS_TO_STAND = ("rest", "pockets", "folded", "step", "bag", "hold")
COATS = ("jacket", "long", "jacket", "parka", "long", "jumper")
HEADS = ("short", "hood", "hat", "long", "bun", "short", "cap")


def _path(c, points, start, end):
    """A limb through several joints that gets thinner."""
    pieces = len(points) - 1
    thick = [start + (end - start) * index / pieces for index in range(pieces + 1)]
    lines = [segment(c.x, c.y, *points[i], *points[i + 1], thick[i], thick[i + 1]) for i in range(pieces)]
    return joined(lines, max(end, 0.6))


def _head(c, x, y, h, kind, side):
    """`y` is the middle of the skull. `side` is where the person looks."""
    shapes = [ellipse(c.x, c.y, x, y, h * 0.050, h * 0.064), segment(c.x, c.y, x - side * h * 0.006, y, x - side * h * 0.012, y + h * 0.10, h * 0.027)]
    if side:
        shapes.append(ellipse(c.x, c.y, x + side * h * 0.030, y + h * 0.030, h * 0.026, h * 0.030))
    if kind == "hood":
        shapes += [ellipse(c.x, c.y, x - side * h * 0.010, y - h * 0.004, h * 0.066, h * 0.078), ellipse(c.x, c.y, x, y + h * 0.075, h * 0.080, h * 0.036)]
    elif kind == "hat":
        shapes += [box(c.x, c.y, x, y - h * 0.034, h * 0.176, h * 0.012, h * 0.006), box(c.x, c.y, x, y - h * 0.064, h * 0.098, h * 0.056, h * 0.018)]
    elif kind == "cap":
        shapes += [ellipse(c.x, c.y, x, y - h * 0.026, h * 0.056, h * 0.046), segment(c.x, c.y, x, y - h * 0.024, x + (side or 1) * h * 0.086, y - h * 0.018, h * 0.009)]
    elif kind == "long":
        shapes.append(ellipse(c.x, c.y, x - side * h * 0.016, y + h * 0.034, h * 0.062, h * 0.092))
    elif kind == "bun":
        shapes.append(ellipse(c.x, c.y, x - side * h * 0.040, y - h * 0.052, h * 0.027, h * 0.025))
    return joined(shapes, h * 0.014)


def _fill(c, shapes, colour, h, rim):
    shape = joined(shapes, h * 0.020)
    mask = c.paint(shape, colour, soft=1.2)
    if rim is not None:
        # What light there is comes from behind and catches the shoulders.
        edge = np.clip(1.0 + shape / (h * 0.016), 0.0, 1.0) * mask
        c.tint(edge * edge, rim, 0.30)


def standing(c, x, foot, tall, colour, seed, pack=False, lean=0.0, arm=0.0, pose="", rim=None):
    """`arm` lifts one hand to something, and `lean` pushes the shoulders over."""
    random = noise.rng(seed * 7919 + 17)
    roll = random.random_sample(9)
    h = tall
    pose = pose or WAYS_TO_STAND[int(roll[0] * len(WAYS_TO_STAND))]
    coat = COATS[int(roll[1] * len(COATS))]
    head = "hood" if pack and roll[2] < 0.5 else HEADS[int(roll[2] * len(HEADS))]
    wide = 0.90 + 0.26 * roll[3]
    side = 1 if roll[4] < 0.5 else -1
    look = 0 if roll[5] < 0.35 else side

    # The weight rests on one leg: the hip goes out over it, and the shoulders lean back.
    hip_x = x + side * h * 0.020
    hip, chest, neck = foot - h * 0.50, foot - h * 0.70, foot - h * 0.835
    top_x = x - side * h * 0.010 + lean * h
    spread = 0.050 + 0.030 * roll[6]
    step = h * (0.07 if pose == "step" else 0.0)
    shapes = []
    for leg, free in ((side, False), (-side, True)):
        knee = (hip_x + leg * h * (0.046 if not free else 0.066), foot - h * 0.26)
        ankle = (x + leg * h * spread + (leg * h * 0.022 if free else 0.0), foot - h * 0.03 - (step if free else 0.0))
        shapes.append(_path(c, [(hip_x + leg * h * 0.034, hip), knee, ankle], h * 0.052 * wide, h * 0.026))
        toe = leg * h * (0.034 if free else 0.018)
        shapes.append(segment(c.x, c.y, ankle[0], ankle[1] + h * 0.012, ankle[0] + toe, ankle[1] + h * 0.022, h * 0.020))

    width = h * 0.100 * wide
    trunk = [(top_x - h * 0.030, neck - h * 0.004), (top_x + h * 0.030, neck - h * 0.004), (top_x + width, neck + h * 0.040)]
    hem = {"jacket": 0.045, "jumper": 0.020, "parka": 0.120, "long": 0.265}[coat]
    flare = {"jacket": 0.080, "jumper": 0.074, "parka": 0.100, "long": 0.112}[coat] * wide * h
    sway = side * h * 0.012
    trunk += [
        (top_x + width * 0.90, chest), (hip_x + h * 0.070 * wide, hip - h * 0.060), (hip_x + flare + sway, hip + h * hem),
        (hip_x - flare + sway, hip + h * hem * 1.06), (hip_x - h * 0.070 * wide, hip - h * 0.060), (top_x - width * 0.90, chest), (top_x - width, neck + h * 0.040),
    ]
    shapes.append(polygon(c.x, c.y, trunk) - h * 0.010)

    for hand in (-1, 1):
        shoulder = (top_x + hand * width * 0.92, neck + h * 0.050)
        if hand == side and arm:
            elbow, wrist = (shoulder[0] + arm * h * 0.6, shoulder[1] + h * 0.10), (shoulder[0] + arm * h * 1.8, shoulder[1] + h * 0.02)
        elif pose == "pockets":
            elbow, wrist = (shoulder[0] + hand * h * 0.050, chest + h * 0.080), (hip_x + hand * h * 0.066, hip - h * 0.010)
        elif pose == "folded":
            elbow, wrist = (shoulder[0] + hand * h * 0.036, chest + h * 0.060), (top_x - hand * h * 0.030, chest + h * 0.020)
        elif pose == "hold" and hand == side:
            elbow, wrist = (shoulder[0] + hand * h * 0.036, chest + h * 0.070), (top_x + hand * h * 0.050, chest - h * 0.040)
        else:
            swing = (roll[7] - 0.4) * h * 0.05 + (h * 0.03 if pose == "step" else 0.0)
            elbow, wrist = (shoulder[0] + hand * h * 0.024, chest + h * 0.075), (shoulder[0] + hand * h * 0.012 + swing * hand, hip + h * 0.045)
        shapes.append(_path(c, [shoulder, elbow, wrist], h * 0.034 * wide, h * 0.019))
        if pose == "bag" and hand == side:
            shapes.append(box(c.x, c.y, wrist[0], wrist[1] + h * 0.095, h * 0.150, h * 0.110, h * 0.030))
            shapes.append(np.abs(ellipse(c.x, c.y, wrist[0], wrist[1] + h * 0.042, h * 0.034, h * 0.040)) - h * 0.006)
    drop = h * (0.012 if roll[8] < 0.5 else 0.0)
    shapes.append(_head(c, top_x + (look * h * 0.010), foot - h * 0.918 + drop, h, head, look))
    _fill(c, shapes, colour, h, rim)
    if pack:
        load = [box(c.x, c.y, top_x, neck + h * 0.145, h * 0.215, h * 0.270, h * 0.055),
                ellipse(c.x, c.y, top_x - side * h * 0.020, neck + h * 0.030, h * 0.090, h * 0.050)]
        load.append(segment(c.x, c.y, top_x - h * 0.105, neck + h * 0.290, top_x + h * 0.105, neck + h * 0.296, h * 0.030))
        _fill(c, load, colour, h, rim)


def sitting(c, x, seat, foot, tall, colour, side, seed=1, rest="lap", head="", bend=0.05, knees=0.0, rim=None):
    """In profile, towards `side`. `rest` is where the hands are: lap, table, chin or knees.
    `knees` lifts them, for somebody who sits on the ground."""
    random = noise.rng(seed * 104729 + 5)
    roll = random.random_sample(3)
    h = tall
    head = head or HEADS[int(roll[0] * len(HEADS))]
    neck = (x + side * h * bend, seat - h * 0.36)
    middle = (x - side * h * 0.020, seat - h * 0.19)
    knee = (x + side * h * 0.235, seat - h * 0.012 - knees * h)
    ankle = (knee[0] + side * h * (0.012 + 0.10 * knees), foot - h * 0.025)
    shapes = [
        # The back is round, because it has been a long day.
        _path(c, [(neck[0], neck[1] + h * 0.030), middle, (x, seat - h * 0.030)], h * 0.070, h * 0.082),
        ellipse(c.x, c.y, neck[0] - side * h * 0.004, neck[1] + h * 0.062, h * 0.074, h * 0.060),
        _path(c, [(x, seat - h * 0.034), knee], h * 0.066, h * 0.044),
        _path(c, [knee, ankle], h * 0.043, h * 0.027),
        segment(c.x, c.y, ankle[0], foot - h * 0.022, ankle[0] + side * h * 0.075, foot - h * 0.014, h * 0.022, h * 0.015),
    ]
    shoulder = (neck[0] + side * h * 0.006, neck[1] + h * 0.066)
    elbow, wrist = {
        "lap": ((x + side * h * 0.052, seat - h * 0.130), (x + side * h * 0.155, seat - h * 0.072)),
        "table": ((x + side * h * 0.100, seat - h * 0.155), (x + side * h * 0.230, seat - h * 0.190)),
        "chin": ((x + side * h * 0.200, seat - h * 0.085), (neck[0] + side * h * 0.075, neck[1] - h * 0.020)),
        "knees": ((x + side * h * 0.120, seat - h * 0.170), (knee[0] + side * h * 0.020, knee[1] - h * 0.020)),
    }[rest]
    shapes.append(_path(c, [shoulder, elbow, wrist], h * 0.036, h * 0.021))
    nod = h * (0.030 if bend > 0.06 else 0.012)
    shapes.append(_head(c, neck[0] + side * nod, neck[1] - h * 0.068 + nod * 0.4, h, head, side))
    _fill(c, shapes, colour, h, rim)


def shadow(c, x, foot, tall, colour, amount=0.4):
    """The dark spot that keeps feet on the ground."""
    spot = ellipse(c.x, c.y, x, foot, tall * 0.17, tall * 0.026)
    c.tint(smooth(0.5 - spot / (tall * 0.06)), colour, amount)
