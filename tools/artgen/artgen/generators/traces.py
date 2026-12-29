"""What is left of what happened: the dead, dried blood, and houses that did not hold.

All of it is months old. It lies flat, and nothing here is fresh or bright, so that new blood and
living bodies still stand out. The dead wear the clothes of ordinary people and have no faces.
"""

import numpy as np

from .. import palette as p
from ..noise import smooth
from ..palette import rgb
from ..registry import sprite
from ..shapes import box, circle, ellipse, joined, polygon, segment, turned

DRY = rgb("3a1a14")
CRUST = rgb("241310")
GREY_SKIN = rgb("8b8272")
JACKETS = {"green": rgb("4d5342"), "navy": rgb("39424f"), "wine": rgb("56373a"), "straw": rgb("85795c")}


def _stain(c, shape, amount=0.72, edge=5.0):
    """Blood that dried: thin in the middle, dark along the rim, and cracked."""
    wander = shape + (c.noise(16, 4) - 0.5) * 20 + (c.noise(5, 3) - 0.5) * 5
    inside = np.clip(-wander / 2.5, 0.0, 1.0)
    rim = np.clip(1.0 - np.abs(wander + edge) / edge, 0.0, 1.0)
    worn = 0.55 + 0.45 * smooth((c.noise(7, 3) - 0.34) * 5.0)
    share = np.clip(inside * worn * amount + rim * inside * 0.22, 0.0, 0.92)
    tone = np.array(DRY) + (np.array(CRUST) - np.array(DRY)) * np.clip(rim + 0.35, 0, 1)[..., None]
    _under(c, tone, share)


def _under(c, tone, share):
    """Lays a stain below whatever is painted already."""
    keep = c.alpha + share * (1.0 - c.alpha)
    mix = np.where(keep > 0, share * (1.0 - c.alpha) / np.maximum(keep, 1e-6), 0.0)[..., None]
    c.colour = c.colour * (1 - mix) + tone * mix
    c.alpha = keep


def _limb(c, points, start, end, colour, lift=7.0):
    pieces = len(points) - 1
    size = [start + (end - start) * i / pieces for i in range(pieces + 1)]
    shape = joined([segment(c.x, c.y, *points[i], *points[i + 1], size[i], size[i + 1]) for i in range(pieces)], 4.0)
    c.paint(c.rough(shape, 1.0, 8), colour, lift=lift, bevel=start, grain=0.28)


def _shoe(c, x, y, dx, dy, colour=p.LEATHER):
    c.paint(segment(c.x, c.y, x, y, x + dx, y + dy, 6.5, 5.0), colour, lift=5, bevel=5, grain=0.25)


def _hand(c, x, y, dx, dy):
    c.paint(ellipse(c.x, c.y, x, y, 5.4, 5.0), GREY_SKIN, lift=3, bevel=4, grain=0.15)
    for side in (-0.6, -0.2, 0.2, 0.6):
        c.paint(segment(c.x, c.y, x, y, x + dx * 9 - dy * side * 8, y + dy * 9 + dx * side * 8, 1.7, 1.2), GREY_SKIN, lift=2, bevel=1.5)


def _back(c, jacket, wide=1.0):
    """A back in a jacket, head towards the right."""
    points = [(-46, -22), (-20, -27), (8, -31), (30, -27), (38, -10), (38, 10), (30, 27), (8, 31), (-20, 27), (-46, 22)]
    body = c.rough(polygon(c.x, c.y, [(x, y * wide) for x, y in points]) - 3, 2.0, 12)
    c.paint(body, JACKETS[jacket], lift=13, bevel=20, grain=0.30)
    c.relief += (c.noise(14, 3) - 0.5) * 6 * np.clip(-body / 5, 0, 1)
    return body


def _skull(c, x, y, hair=rgb("2a211a")):
    c.paint(ellipse(c.x, c.y, x, y, 15.5, 13.0), GREY_SKIN, lift=9, bevel=12, grain=0.15)
    crown = ellipse(c.x, c.y, x - 1.5, y, 15.5, 13.6) + (c.noise(5, 3) - 0.5) * 7
    c.paint(crown, hair, lift=2, bevel=4, grain=0.4)


def _aged(c):
    """Rain, dust and time."""
    c.tint(smooth((c.noise(40, 4) - 0.46) * 4) * c.alpha, rgb("6a6152"), 0.32)
    c.grime(0.45, 40)
    c.finish(outline=0.55)


@sprite("traces.body_prone", 288, 192, jacket="green", trouser=p.DENIM)
@sprite("traces.body_prone_wine", 288, 192, jacket="wine", trouser=rgb("4a4338"))
def body_prone(c, jacket, trouser):
    """Face down with one arm out, a few steps short of a door."""
    _limb(c, [(-34, -12), (-72, -20), (-106, -13)], 12, 8, trouser)
    _limb(c, [(-34, 12), (-66, 28), (-90, 50)], 12, 8, trouser)
    _shoe(c, -110, -12, -15, -5)
    _shoe(c, -94, 55, -11, 9)
    _limb(c, [(26, 24), (52, 42), (92, 36)], 9, 6.5, JACKETS[jacket])
    _hand(c, 99, 35, 1.0, -0.1)
    _limb(c, [(24, -24), (6, -50), (-24, -54)], 9, 6.5, JACKETS[jacket])
    _hand(c, -31, -54, -1.0, 0.0)
    body = _back(c, jacket)
    c.tint(smooth((c.noise(18, 4) - 0.54) * 8) * np.clip(-body / 3, 0, 1), CRUST, 0.85)
    _skull(c, 55, -4)
    _stain(c, ellipse(c.x, c.y, 24, 6, 74, 52))
    _aged(c)


@sprite("traces.body_curled", 208, 176)
def body_curled(c):
    """On the side, knees drawn up, arms around the head."""
    trouser = rgb("565047")
    _limb(c, [(-34, 8), (-6, 46), (-44, 60)], 13, 8, trouser)
    _limb(c, [(-36, -2), (6, 36), (-32, 50)], 13, 8, trouser)
    _shoe(c, -50, 62, -13, 2)
    body = c.rough(joined([segment(c.x, c.y, -36, -4, 24, -22, 24, 26), ellipse(c.x, c.y, -34, 0, 22, 22)], 10), 2.0, 12)
    c.paint(body, JACKETS["straw"], lift=14, bevel=20, grain=0.3)
    c.relief += (c.noise(14, 3) - 0.5) * 6 * np.clip(-body / 5, 0, 1)
    _skull(c, 56, -10, rgb("6a655c"))
    _limb(c, [(24, -36), (56, -40), (76, -16)], 9, 6, JACKETS["straw"])
    _hand(c, 77, -10, -0.2, 1.0)
    _limb(c, [(22, 0), (46, 16), (70, 8)], 9, 6, JACKETS["straw"])
    _stain(c, ellipse(c.x, c.y, 10, 4, 58, 44), 0.6)
    _aged(c)


@sprite("traces.body_sitting", 208, 144)
def body_sitting(c):
    """Back against a wall on the left, legs out, chin on the chest."""
    trouser = rgb("3c4048")
    _limb(c, [(-34, -13), (6, -20), (50, -26)], 12, 8, trouser)
    _limb(c, [(-34, 13), (8, 16), (46, 30)], 12, 8, trouser)
    _shoe(c, 56, -27, 12, -5)
    _shoe(c, 52, 33, 10, 7)
    body = c.rough(ellipse(c.x, c.y, -52, 0, 21, 33) - 1, 1.6, 10)
    c.paint(body, JACKETS["navy"], lift=16, bevel=17, grain=0.3)
    c.tint(smooth((c.noise(14, 4) - 0.50) * 7) * np.clip(-body / 3, 0, 1), CRUST, 0.85)
    for side in (-1, 1):
        _limb(c, [(-50, side * 28), (-26, side * 40), (0, side * 38)], 8.5, 6, JACKETS["navy"])
        _hand(c, 7, side * 38, 1.0, 0.0)
    _skull(c, -40, 3)
    _stain(c, ellipse(c.x, c.y, -22, 2, 48, 44))
    _aged(c)


@sprite("traces.body_bones", 256, 144)
def body_bones(c):
    """Picked clean, and pulled apart by whatever did it."""
    bone = rgb("a59c86")
    rag = c.rough(ellipse(c.x, c.y, -8, 0, 54, 27), 7, 14)
    c.paint(np.maximum(rag, (c.noise(12, 4) - 0.56) * 60), JACKETS["green"], lift=2, bevel=4, grain=0.35)
    for x in range(-34, 26, 5):
        c.paint(ellipse(c.x, c.y, x, 0, 2.4, 3.4), bone, lift=4, bevel=2.5)
    for index in range(6):
        x = -8 + index * 6
        for side in (-1, 1):
            c.paint(segment(c.x, c.y, x, side * 3, x - 3, side * 13, 1.7, 1.6), bone, lift=4, bevel=1.6)
            c.paint(segment(c.x, c.y, x - 3, side * 13, x - 9, side * (20 - index % 2 * 4), 1.6, 0.8), bone, lift=3, bevel=1.5)
    c.paint(ellipse(c.x, c.y, -40, 0, 9, 14), bone, lift=5, bevel=6)
    for ends in ((-50, -9, -84, -26), (-50, 9, -72, 34), (-90, -22, -112, 4), (32, -18, 56, -40), (62, -42, 84, -34), (28, 22, 40, 48)):
        c.paint(segment(c.x, c.y, *ends, 2.3), bone, lift=4, bevel=2.2)
        for x, y in (ends[:2], ends[2:]):
            c.paint(circle(c.x, c.y, x, y, 3.7), bone, lift=4, bevel=3)
    c.paint(ellipse(c.x, c.y, 60, 8, 14, 11.5), bone, lift=9, bevel=11, grain=0.1)
    c.paint(ellipse(c.x, c.y, 74, 9, 6, 7.5), bone, lift=4, bevel=5)
    for y in (4, 13):
        c.paint(ellipse(c.x, c.y, 68, y, 3.4, 2.7), p.INK, lift=-5)
    _stain(c, ellipse(c.x, c.y, 0, 2, 70, 36), 0.55)
    _aged(c)


@sprite("traces.drag", 512, 128)
def drag(c):
    """Somebody was pulled along on their back, and held on for a while."""
    across = c.y + (c.noise(120, 2) - 0.5) * 26
    along = np.clip((c.x + 250) / 500, 0.0, 1.0)
    width = 26 - along * 9
    streaks = c.noise(7, 4, stretch=22)
    lies = np.clip((width - np.abs(across)) / 5, 0, 1) * smooth((streaks - 0.30 - along * 0.20) * 6)
    lies = lies * np.clip((250 - np.abs(c.x)) / 26, 0, 1)
    _under(c, np.array(DRY)[None, None, :] * np.ones((*c.alpha.shape, 1)), lies * (0.78 - along * 0.30))
    random = c.random()
    for side in (-1, 1):
        for finger in range(4):
            y = side * (34 + finger * 4.0)
            start = -190 + random.random_sample() * 16
            line = np.clip(1.1 - segment(c.x, across, start, y, start + 150 + 40 * random.random_sample(), y - side * 8, 0.9), 0, 1)
            _under(c, np.array(CRUST)[None, None, :] * np.ones((*c.alpha.shape, 1)), line * 0.62)
    c.finish(outline=0.0)


@sprite("traces.pool_dry", 224, 192, size=66)
@sprite("traces.pool_dry_small", 128, 112, size=30)
def pool(c, size):
    _stain(c, ellipse(c.x, c.y, 0, 0, size, size * 0.8), 0.78, size * 0.10)
    random = c.random()
    for _ in range(9):
        x, y = (random.random_sample(2) - 0.5) * (c.width - 24, c.height - 24)
        spot = np.clip(0.8 - circle(c.x, c.y, x, y, 1.2 + 3.2 * random.random_sample()), 0, 1)
        _under(c, np.array(CRUST)[None, None, :] * np.ones((*c.alpha.shape, 1)), spot * 0.7)
    c.finish(outline=0.0)


def _print(c, x, y, angle, smear, amount):
    """One hand, fingers towards the right before it is turned. `smear` pulls it back."""
    px, py = turned(c.x - x, c.y - y, angle)
    shape = joined([ellipse(px, py, 0, 0, 7.0, 7.6)] + [
        segment(px, py, 5, s * 4.2, 16 - abs(s) * 2.0, s * 6.4, 2.1, 1.7) for s in (-1.35, -0.45, 0.45, 1.35)
    ] + [segment(px, py, -2, 6, 6, 14, 2.2, 1.8)], 1.5)
    mark = np.clip(0.8 - shape, 0, 1) * (0.45 + 0.55 * smooth((c.noise(5, 3) - 0.38) * 5))
    tail = np.clip((7.5 - np.abs(py)) / 2, 0, 1) * np.clip(1 + px / max(smear, 1), 0, 1) * (px < 0)
    mark = np.maximum(mark, tail * smooth((c.noise(4, 3) - 0.45) * 6) * 0.8 * (smear > 0))
    _under(c, np.array(DRY)[None, None, :] * np.ones((*c.alpha.shape, 1)), mark * amount)


@sprite("traces.hands_door", 160, 128)
def hands_door(c):
    """On the step of a door that nobody opened."""
    for x, y, angle, smear in ((14, -28, 6, 30), (30, 8, -12, 52), (-4, 36, 10, 20), (46, -10, 2, 0), (40, 34, -20, 36)):
        _print(c, x, y, angle, smear, 0.80)
    c.finish(outline=0.0)


@sprite("traces.hands_crawl", 384, 96)
def hands_crawl(c):
    """Left, right, left, and then no more."""
    for index in range(6):
        side = 1 if index % 2 else -1
        _print(c, -150 + index * 54, side * 20, side * -9, 22, 0.85 - index * 0.11)
    middle = np.clip((13 - np.abs(c.y + (c.noise(60, 2) - 0.5) * 16)) / 5, 0, 1)
    streak = smooth((c.noise(6, 4, stretch=18) - 0.46) * 7) * np.clip((140 - c.x) / 260, 0, 1) * np.clip((c.x + 186) / 20, 0, 1)
    _under(c, np.array(DRY)[None, None, :] * np.ones((*c.alpha.shape, 1)), middle * streak * 0.62)
    c.finish(outline=0.0)


@sprite("traces.nest", 256, 224)
def nest(c):
    """Bedding, coats and hair, trodden into a ring. Something still sleeps here by day."""
    random = c.random()
    reach = np.sqrt((c.x / 1.12) ** 2 + c.y**2)
    ring = np.abs(reach - 62 + (c.noise(30, 3) - 0.5) * 22) - 27
    c.paint(c.rough(ring, 5, 12), rgb("4c443a"), lift=16, bevel=20, grain=0.4)
    c.paint(c.rough(circle(c.x / 1.1, c.y, 0, 0, 42), 4, 10), rgb("2f2923"), lift=2, bevel=6, grain=0.35)
    cloths = list(JACKETS.values()) + [p.LINEN, rgb("6b5a58")]
    for index in range(16):
        at = random.random_sample(2) * 2 - 1
        at = at / max(np.sqrt((at**2).sum()), 1e-3) * (52 + 26 * random.random_sample())
        x, y = turned(c.x - at[0] * 1.12, c.y - at[1], 360 * random.random_sample())
        cloth = c.rough(box(x, y, 0, 0, 34 + 24 * random.random_sample(), 18 + 10 * random.random_sample(), 5), 4, 9)
        c.paint(cloth, np.array(cloths[index % len(cloths)]) * 0.85, lift=5, bevel=7, grain=0.35)
    for _ in range(26):
        x, y = (random.random_sample(2) - 0.5) * (120, 104)
        dx, dy = (random.random_sample(2) - 0.5) * 34
        c.paint(segment(c.x, c.y, x, y, x + dx, y + dy, 1.2, 0.5), rgb("1f1a16"), lift=1)
    for _ in range(5):
        x, y = (random.random_sample(2) - 0.5) * (70, 56)
        dx, dy = (random.random_sample(2) - 0.5) * 26
        c.paint(segment(c.x, c.y, x, y, x + dx, y + dy, 2.0), rgb("a59c86"), lift=3, bevel=2)
    _stain(c, circle(c.x, c.y, 0, 0, 78), 0.5)
    c.grime(0.5, 40)
    c.finish(outline=0.5)


@sprite("traces.barricade", 288, 192)
def barricade(c):
    """Boards that were nailed over a door, on the left, and burst out into the street."""
    random = c.random()
    for index, (x, y, long, angle) in enumerate((
        (-62, -40, 120, 12), (-30, 8, 150, -24), (-66, 46, 104, 38), (40, -30, 92, -52), (56, 40, 84, 14), (-88, 2, 70, 80), (92, -4, 60, 35),
    )):
        px, py = turned(c.x - x, c.y - y, angle)
        snapped = px - long / 2 + 5 + (c.noise(5, 3, stretch=1.0) - 0.5) * 34 + np.abs(py) * 0.8
        board = np.maximum(box(px, py, 0, 0, long, 17, 1), snapped)
        wood = (p.WOOD, p.WOOD_PALE, p.WOOD_DARK)[index % 3]
        c.paint(board, np.array(wood) * (0.75 + 0.3 * random.random_sample()), lift=6, bevel=3, grain=0.45)
        c.tint(np.clip(0.9 - np.abs((py + 8) % 6 - 3), 0, 1) * np.clip(-board, 0, 1), p.INK, 0.30)
        for nail in (-long / 2 + 7, -long / 2 + 12):
            c.paint(circle(px, py, nail, 3 - (nail % 2) * 5, 1.4), p.RUST, lift=2, shine=0.4)
    for _ in range(34):
        x, y = (random.random_sample(2) - 0.5) * (250, 160)
        dx, dy = random.random_sample() * 14, (random.random_sample() - 0.5) * 12
        c.paint(segment(c.x, c.y, x, y, x + dx, y + dy, 1.3, 0.3), p.WOOD_PALE, lift=1.5)
    _stain(c, ellipse(c.x, c.y, -70, 6, 44, 30), 0.55)
    c.grime(0.35, 40)
    c.finish(outline=0.55)


@sprite("traces.belongings", 224, 176)
def belongings(c):
    """A suitcase that came open while somebody ran."""
    px, py = turned(c.x + 34, c.y + 14, 18)
    for side, tone in ((-26, 1.0), (24, 0.8)):
        c.paint(box(px, py, 0, side, 84, 46, 6), np.array(p.LEATHER) * 1.2 * tone, lift=9, bevel=5, grain=0.25)
        c.carve(box(px, py, 0, side, 72, 35, 3), 5, 0.55, 3)
    for x, y, long, high, angle, tone in (
        (-20, -36, 46, 26, 40, JACKETS["wine"]), (22, 16, 52, 30, -18, p.LINEN), (60, -28, 44, 24, 65, JACKETS["navy"]), (54, 46, 36, 22, 10, rgb("77707c")),
    ):
        qx, qy = turned(c.x - x, c.y - y, angle)
        c.paint(c.rough(box(qx, qy, 0, 0, long, high, 5), 4, 10), tone, lift=5, bevel=6, grain=0.3)
    _shoe(c, 84, 8, 15, 6)
    _shoe(c, -78, 54, 9, 13)
    for x, y, angle in ((24, -56, 12), (84, -58, 50), (6, 60, -30)):
        qx, qy = turned(c.x - x, c.y - y, angle)
        c.paint(box(qx, qy, 0, 0, 19, 14, 0), rgb("a39b86"), lift=1)
        c.tint(np.clip(0.5 - box(qx, qy, 0, 0, 14, 9, 0), 0, 1), rgb("5a564c"), 0.8)
    c.grime(0.5, 30)
    c.finish(outline=0.55)


@sprite("traces.claws", 192, 128)
def claws(c):
    """Four fingers, again and again, in the same place."""
    random = c.random()
    for _ in range(5):
        x, y = -52 + 34 * random.random_sample(), (random.random_sample() - 0.5) * 60
        slope = (random.random_sample() - 0.5) * 0.5
        long = 60 + 44 * random.random_sample()
        for finger in range(4):
            line = segment(c.x, c.y, x + finger * 3, y + finger * 6.5, x + long - finger * 5, y + finger * 6.5 + long * slope, 1.5, 0.3)
            mark = np.clip(1.0 - line, 0, 1)
            _under(c, np.array(p.INK)[None, None, :] * np.ones((*c.alpha.shape, 1)), mark * 0.72)
    c.finish(outline=0.0)
