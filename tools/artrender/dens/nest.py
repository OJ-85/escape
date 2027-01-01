"""ART-38. The den below Millrace. All lengths are in pixels at 128 px/m."""

import hashlib
import json
from math import degrees, sin, cos, tau, atan2, hypot
from random import Random

from artgen import palette as p
from things.studio import ROOT, render

B, S, L, D = p.BONE, p.BONE_SHADE, p.BRUISE, p.BLOOD_DARK


def sac(v, x, y, z, w, h, tone, a=0):
    v(x, y, z, w, h, tone, a, depth=min(w, h) * 0.47, shine=46, round=True)


def cord(v, x, y, nx, ny, z, w, tone):
    a = degrees(atan2(ny - y, nx - x))
    sac(v, (x + nx) / 2, (y + ny) / 2, z, hypot(nx - x, ny - y) + w * 0.84, w, tone, a)


def roots(v, r, span, count, base, branches=True, colour=S):
    def grow(x, y, a, length, width, n, fork):
        for i in range(n):
            a += r.uniform(-0.45, 0.45)
            dx, dy = length * cos(a) / n, length * sin(a) / n
            next_w = width * (1 - 0.79 * i / n)
            cord(
                v,
                x,
                y,
                x + dx,
                y + dy,
                10 + i,
                next_w,
                colour if fork else (L if i < 2 else S),
            )
            if fork and i in (1, 3, 5):
                grow(
                    x + dx,
                    y + dy,
                    a + r.choice([-1, 1]) * r.uniform(0.56, 1.3),
                    length * (0.12 if i == 5 else 0.29),
                    width * 0.53,
                    4,
                    False,
                )
            x += dx
            y += dy
            if fork and i == 2:
                sac(v, x, y, 18, next_w * 0.86, next_w * 0.77, B)

    for i in range(count):
        grow(
            0,
            0,
            tau * (i + r.uniform(-0.22, 0.22)) / count,
            span * r.uniform(0.65, 1.0),
            base * r.uniform(0.65, 1.1),
            7,
            branches,
        )


def heart(v, cut):
    r = Random(72)
    roots(v, r, 146, 11, 24, False)
    for i in range(19):
        x, y = r.uniform(-86, 86), r.uniform(-67, 67)
        sac(v, x, y, 20, 85, 66, D if cut else L, r.randrange(180))
        if not cut:
            sac(v, x, y, 35, 60, 48, S, r.randrange(180))
    sac(v, 0, 0, 42, 204, 115 if cut else 74, D)
    for i in range(5):
        y = i * 13 - 26
        cord(v, -90, y, 86, y - 7, 75, 12 if cut else 17, D if cut else L)
    # Pairs of ribs arch over a split, with the severed ends splayed out.
    for i in range(6):
        x = i * 31 - 78 + r.uniform(-5, 5)
        reach = 84 - abs(x) * 0.24
        for sign in (-1, 1):
            stop = sign * (r.uniform(35, 51) if cut else r.uniform(8, 18))
            bend = x + sign * r.uniform(8, 18)
            cord(v, x - 8, sign * reach, bend, sign * 55, 77, 24, S)
            cord(v, bend, sign * 55, x - 3, stop, 87, 18, B if not cut else S)
            sac(v, x - 3, stop, 93, 13, 16, D if cut else B)
    if cut:
        for i in range(11):
            sac(
                v,
                r.uniform(-92, 92),
                r.uniform(-42, 42),
                100,
                r.uniform(4, 17),
                7,
                p.BLOOD,
                i * 47,
            )


def bloom(v, picked):
    roots(v, Random(9), 117, 9, 13, False)
    sac(v, 0, 0, 24, 108, 100, L)
    for layer, count in enumerate([10, 7, 5]):
        if picked and layer > 0:
            break
        for i in range(count):
            a = tau * i / count + layer * 0.34
            d = 45 - layer * 13
            sac(
                v,
                d * cos(a),
                d * sin(a),
                42 + layer * 16,
                24 if picked else 76 - layer * 14,
                32 if picked else 46 - layer * 7,
                S if not layer else B,
                degrees(a) + 29,
            )
    sac(v, 0, 0, 87, 55 if picked else 33, 41 if picked else 34, D if picked else L)
    if not picked:
        for i in range(8):
            sac(v, 11 * cos(i * tau / 8), 11 * sin(i * tau / 8), 102, 7, 7, B)


def wall(v):
    r = Random(28)
    for i in range(17):
        x = i * 28 - 224 + r.uniform(-4, 4)
        y = r.uniform(-42, -3)
        end = r.uniform(5, 76)
        sac(v, x, -43, 18, 47, 63, S if i % 2 else L, r.uniform(-18, 18))
        cord(v, x, -38, x + 10, end * 0.58, 36, 13, S)
        cord(v, x + 10, end * 0.58, x, end, 37, 5, B)
        sac(v, x, y, 51, r.uniform(18, 37), r.uniform(15, 35), B if i % 3 else L, 47)
        sac(v, x + 10, y - 9, 60, 12, 10, S)


def cocoon(v):
    sac(v, 0, 0, 22, 93, 262, L)
    for i in range(7):
        y = i * 32 - 96
        width = 106 - abs(y) * 0.44
        sac(v, 0, y, 39, width, 74, S, 13 * (-1) ** i)
        cord(v, -width * 0.50, y - 19, width * 0.5, y + 21, 68, 8, B)
        cord(v, -width * 0.45, y + 25, width * 0.46, y - 22, 72, 5, B)
    for i in range(5):
        sac(v, 42 + sin(i) * 10, i * 17 - 38, 76, 21, 24, L, -35)


def opening(v, key):
    if key == "entrance":
        v(0, 0, 4, 236, 170, p.STEEL_DARK)
        v(0, 0, 10, 218, 148, p.INK)
        for i in range(6):
            v(0, i * 20 - 58, 16, 194, 16, p.TAR if i >= 4 else p.STEEL_DARK)
            v(0, i * 20 - 51, 21, 193, 3, p.INK if i < 4 else p.STEEL)
        for x in (-102, 102):
            v(x, 0, 24, 8, 157, p.STEEL, shine=48)
        for i in range(9):
            v(i * 22 - 87, -79, 24, 13, 10, p.HAZARD, 22)
        for i in range(4):
            cord(v, -108, -67 + i * 16, -28 + i * 11, -38 + i * 8, 31, 5, S)
        return
    r = Random(79)
    if key == "landing":
        for i in range(27):
            x, y = r.uniform(-61, 61), r.uniform(-60, 60)
            v(
                x,
                y,
                10 + i * 0.2,
                r.uniform(9, 24),
                r.uniform(6, 17),
                p.CONCRETE if i % 4 else p.DIRT,
                i * 64,
            )
        return
    for i in range(16):
        a = tau * i / 16
        v(
            71 * cos(a),
            71 * sin(a),
            21,
            36,
            27,
            p.CONCRETE if i % 3 else p.STEEL_DARK,
            degrees(a) + r.uniform(-9, 9),
        )
    sac(v, 0, 0, 32, 134, 131, p.INK)
    for x in (-27, 27):
        v(x, 39, 70, 6, 79, p.RUST, shine=47)
    for y in (21, 43, 65):
        v(0, y, 75, 58, 8, p.STEEL_DARK if y < 40 else p.STEEL, shine=62)


def hardware(v, key):
    if key == "lamp":
        v(0, 0, 8, 117, 44, p.STEEL_DARK)
        v(0, 0, 13, 108, 37, p.INK)
        for y in (-7, 7):
            v(0, y, 18, 98, 11, p.REFLECTOR, shine=99)
        for x in range(-43, 44, 21):
            v(x, 0, 23, 5, 39, p.STEEL, shine=65)
    elif key == "boiler":
        for y in (-37, 37):
            v(98, y, 17, 85, 17, p.RUST, shine=62)
            v(120, y, 28, 12, 24, p.STEEL, shine=34)
        v(-31, 0, 22, 209, 111, p.STEEL_DARK, depth=70, round=True, shine=42)
        for x in (-93, -52, 11, 42):
            v(x, 0, 57, 15, 109, p.RUST, depth=9, shine=52)
            v(x, 0, 64, 5, 111, p.STEEL, shine=49)
        sac(v, -14, 0, 68, 48, 48, p.RUBBER)
        sac(v, -14, 0, 80, 31, 31, p.LINEN)
        v(-11, -1, 90, 17, 4, p.INK, -45)
    else:
        on = key == "breaker_on"
        v(0, 0, 8, 76, 102, p.STEEL_DARK)
        v(0, 0, 13, 66, 92, p.STEEL, shine=43)
        v(0, 7, 20, 46, 61, p.INK)
        v(-16, -35, 21, 24, 9, p.REFLECTOR if on else p.RUBBER)
        v(18, -35, 21, 16, 9, p.RUBBER if on else p.HAZARD)
        for x in (-15, 15):
            v(x, 5, 24, 6, 46, p.STEEL, shine=40)
        v(0, -14 if on else 24, 30, 51, 16, p.HAZARD, depth=12, shine=32)


def build(v, key):
    if key == "heart_veins":
        roots(v, Random(27), 365, 16, 32)
    elif key in ("heart", "heart_cut"):
        heart(v, key == "heart_cut")
    elif key.startswith("den_threads"):
        thin = key.endswith("thin")
        roots(v, Random(35 if thin else 41), 236, 7 if thin else 12, 13 if thin else 20)
    elif key == "den_petal":
        sac(v, 0, 0, 8, 72, 48, S, -8)
        sac(v, -2, -4, 15, 66, 34, B, -10)
        cord(v, -31, 5, 21, -4, 23, 4, S)
    elif key.startswith("den_bloom"):
        bloom(v, key.endswith("picked"))
    elif key == "den_wall_growth":
        wall(v)
    elif key == "den_cocoon":
        cocoon(v)
    elif key == "plug":
        roots(v, Random(53), 82, 13, 15, False)
        for i in range(11):
            sac(
                v,
                38 * cos(1.7 * i),
                34 * sin(1.7 * i),
                35 + i,
                45,
                33,
                S if i % 2 else B,
                i * 53,
            )
        sac(v, 0, 0, 55, 47, 40, L)
    elif key in ("shaft", "landing", "entrance"):
        opening(v, key)
    elif key in ("sheet", "linen"):
        if key == "sheet":
            for i in range(7):
                v(
                    i * 15 - 45,
                    6 * sin(i * 1.8),
                    i * 2,
                    24,
                    33,
                    p.LINEN if i % 2 else p.PAINT,
                    i * 74,
                )
        else:
            r = Random(64)
            for i in range(12):
                x, y = 74 * cos(i * 1.7), 54 * sin(i * 1.7)
                v(x, y, i * 11, 102, 81, p.LINEN if i % 2 else p.PAINT, i * 51)
                for j in range(3):
                    v(
                        x + r.uniform(-11, 11),
                        y + r.uniform(-26, 26),
                        i * 11 + 4 + j,
                        83,
                        29,
                        p.PAINT if j < 2 else p.LINEN,
                        i * 51 + r.uniform(-20, 20),
                        round=True,
                    )
                if i % 3 == 0:
                    v(x, y, i * 11 + 10, 89, 6, p.CLOTH_BLUE, i * 51)
    elif key == "yellow_hat":
        sac(v, 0, 2, 8, 42, 30, p.HAZARD)
        sac(v, -4, -1, 16, 32, 34, p.HELMET)
        v(-4, 0, 25, 32, 5, p.PAINT_YELLOW)
    elif key in ("lamp", "breaker_off", "breaker_on", "boiler"):
        hardware(v, key)
    else:
        raise ValueError(key)


def shelve_brennock():
    """Let the demo cut recognise the laundry and subway props."""
    manifest = ROOT / "assets/manifest/rendered_art_38.json"
    hashes = ROOT / "tools/artrender/hashes/art_38.json"
    entries = json.loads(manifest.read_text())
    digests = {}
    for entry in entries:
        source = ROOT / entry["path"]
        if source.stem.removesuffix("_n").removesuffix("_s") in (
            "linen",
            "sheet",
            "yellow_hat",
        ):
            target = source.parent / "brennock" / source.name
            target.parent.mkdir(exist_ok=True)
            if source.suffix == ".tres":
                source.write_text(
                    source.read_text().replace("/dens/", "/dens/brennock/")
                )
            else:
                meta = source.with_suffix(".png.import")
                dest = target.with_suffix(".png.import")
                if dest.exists():
                    meta.unlink()
                else:
                    meta.rename(dest)
            source.replace(target)
            entry["path"] = str(target.relative_to(ROOT))
        digests[entry["path"]] = hashlib.sha256(
            (ROOT / entry["path"]).read_bytes()
        ).hexdigest()
    manifest.write_text("[\n  " + ",\n  ".join(map(json.dumps, entries)) + "\n]\n")
    hashes.write_text(json.dumps(digests, sort_keys=True, indent=2) + "\n")


if __name__ == "__main__":
    render(38, "dens", build)
    shelve_brennock()
