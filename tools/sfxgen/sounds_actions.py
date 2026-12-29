"""What the player does: footsteps by ground, climbing, weapons, looting, building and traps."""

from functools import partial

import numpy as np
from sounds import (
    GLASS, METAL, WOOD, Recipe, Rng, burning_hit, click, clicks, creak, grunt, hit, knock, rustle,
    shatter, shot, slice_hit, step, thump, whoosh, zap,
)
from sounds_infected import splash
from synth import (
    crackle, curve, decay, drive, filtered, mix, noise, struck, sweep, unit, wobble,
)


def on_wood(rng: Rng) -> np.ndarray:
    board = struck(0.25, 110 * rng.uniform(0.85, 1.2), WOOD, 0.028)
    squeak = creak(rng, 0.2, 60, 30) * (0.35 if rng.random() < 0.4 else 0.0)
    return mix(0.32, (0, 0.8, step(rng, 1.0)), (0.002, 0.7, board), (0.05, 0.4, squeak))


def on_gravel(rng: Rng) -> np.ndarray:
    stones = crackle(rng, 0.24, 230, 0.003) * curve(0.24, (0, 0.4), (0.05, 1), (0.24, 0))
    return mix(0.3, (0, 0.5, thump(0.2, 110, 55, 0.02)), (0, 1.0, filtered(stones, 700, 8000)))


def on_grass(rng: Rng) -> np.ndarray:
    blades = noise(rng, 0.28, 1500, 9000) * curve(0.28, (0, 0), (0.06, 1), (0.16, 0.5), (0.28, 0))
    return mix(0.3, (0, 0.8, thump(0.2, 90, 45, 0.026)), (0, 0.45, blades))


def on_metal(rng: Rng) -> np.ndarray:
    ring = struck(0.5, 290 * rng.uniform(0.88, 1.15), METAL, 0.07)
    return mix(0.55, (0, 0.7, step(rng, 1.0)), (0, 0.5, ring))


def on_tile(rng: Rng) -> np.ndarray:
    heel = struck(0.12, 760 * rng.uniform(0.9, 1.12), WOOD, 0.01)
    return mix(0.24, (0, 0.8, step(rng, 1.0)), (0, 0.45, heel))


def on_wet(rng: Rng) -> np.ndarray:
    return mix(0.4, (0, 0.7, thump(0.2, 100, 48, 0.022)), (0.005, 0.8, splash(rng, 0.34)))


SURFACES: dict[str, Recipe] = {
    "wood": on_wood, "gravel": on_gravel, "grass": on_grass, "metal": on_metal, "tile": on_tile,
    "wet": on_wet,
}


def cloth(rng: Rng, seconds: float) -> np.ndarray:
    return rustle(rng, seconds, 500, 5500, 14)


def slide(rng: Rng, seconds: float) -> np.ndarray:
    grind = noise(rng, seconds, 300, 4500) * curve(seconds, (0, 0), (0.05, 1), (seconds * 0.6, 0.6), (seconds, 0))
    return mix(seconds, (0, 0.9, grind), (0, 0.5, thump(0.2, 120, 60, 0.03)))


def grab(rng: Rng) -> np.ndarray:
    slap = noise(rng, 0.1, 500, 4000) * decay(0.1, 0.014)
    return mix(0.4, (0, 0.9, slap), (0.03, 0.5, cloth(rng, 0.3)), (0, 0.4, knock(rng, 210, 0.012)))


def landing(rng: Rng, weight: float) -> np.ndarray:
    return mix(0.45, (0, weight, thump(0.4, 120, 42, 0.05)), (0, 0.8, step(rng, weight)),
               (0.03, 0.4, cloth(rng, 0.3)))


def zipline(rng: Rng) -> np.ndarray:
    seconds = 1.8
    whine = sweep(seconds, 420, 980) * 0.25 + noise(rng, seconds, 900, 5000) * (0.7 + 0.3 * wobble(rng, seconds, 40))
    return mix(seconds, (0, 0.6, click(rng, 700)), (0, 1, whine * curve(seconds, (0, 0), (0.3, 0.7), (1.5, 1), (1.8, 0))))


def grapple(rng: Rng, lands: bool) -> np.ndarray:
    rope = whoosh(rng, 0.45, 300, 4500)
    hook = struck(0.5, 1250, METAL, 0.07)
    return mix(0.9, (0, 0.8, rope), (0.4, 0.9 if lands else 0.4, hook), (0.4, 0.5, knock(rng, 240, 0.02)))


def takedown(rng: Rng) -> np.ndarray:
    snap = crackle(rng, 0.12, 120, 0.004)
    return mix(1.0, (0, 0.5, cloth(rng, 0.4)), (0.08, 0.35, grunt(rng, 120, 85, 0.3, 0.7)),
               (0.42, 1.0, hit(rng, 0.9, 0.5, 0.9)), (0.43, 0.6, snap), (0.7, 0.6, thump(0.3, 95, 40, 0.05)))


def reload(rng: Rng, *moves: tuple[float, float, str]) -> np.ndarray:
    """Clicks, slides and drops, each with a start and a pitch."""
    parts = []
    for start, pitch, move in moves:
        if move == "slide":
            part = mix(0.2, (0, 0.6, noise(rng, 0.09, 1200, 7000) * curve(0.09, (0, 0), (0.05, 1), (0.09, 0))),
                       (0.08, 1.0, click(rng, pitch, 0.012)))
        elif move == "shell":
            part = mix(0.2, (0, 0.5, rustle(rng, 0.1, 900, 5000, 20)), (0.07, 0.8, knock(rng, pitch, 0.008)))
        elif move == "string":
            part = mix(0.7, (0, 0.8, creak(rng, 0.55, 30, 90)), (0.55, 1.0, click(rng, pitch, 0.012)))
        else:
            part = click(rng, pitch, 0.01)
        parts.append((start, 0.9, part))
    return mix(moves[-1][0] + 0.75, *parts)


def hammer(rng: Rng, blows: int) -> np.ndarray:
    parts = []
    for index in range(blows):
        nail = struck(0.2, 1500 + index * 140, METAL[:3], 0.012)
        blow = mix(0.35, (0, 1, knock(rng, 170, 0.025)), (0, 0.4, nail))
        parts.append((index * 0.24 + rng.uniform(0, 0.03), rng.uniform(0.8, 1), blow))
    return mix(blows * 0.24 + 0.2, *parts)


def saw(rng: Rng) -> np.ndarray:
    strokes = []
    for index in range(4):
        rasp = noise(rng, 0.24, 700, 5500) * (0.6 + 0.4 * np.sign(wobble(rng, 0.24, 300)))
        strokes.append((index * 0.27, 1.0 if index % 2 else 0.7,
                        rasp * curve(0.24, (0, 0), (0.06, 1), (0.2, 0.8), (0.24, 0))))
    return mix(1.2, *strokes)


def pour(rng: Rng, seconds: float) -> np.ndarray:
    glugs = [(i * 0.21, 0.6, sweep(0.16, 170 + i * 16, 320 + i * 26) * decay(0.16, 0.04, 0.02))
             for i in range(int(seconds / 0.21) - 1)]
    return mix(seconds, (0, 0.35, noise(rng, seconds, 600, 4500) * curve(seconds, (0, 0), (0.1, 1), (seconds - 0.2, 1), (seconds, 0))), *glugs)


def engine(rng: Rng, start: float, end: float, seconds: float, coughs: int) -> np.ndarray:
    """A small motor that catches, or that dies."""
    rate = np.geomspace(start, end, round(seconds * 44100))
    beat = np.abs(np.sin(np.pi * np.cumsum(rate) / 44100)) ** 3
    body = drive(noise(rng, seconds, 40, 900) * beat, 2)
    pulls = [(i * 0.33, 0.8, rustle(rng, 0.28, 300, 2500, 40)) for i in range(coughs)]
    shape = curve(seconds, (0, 0.15 if coughs else 1.0), (coughs * 0.33 + 0.01, 1), (seconds - 0.25, 0.8), (seconds, 0))
    return mix(seconds, (0, 1, body * shape), *pulls)


def coins(rng: Rng) -> np.ndarray:
    parts = [(rng.uniform(0, 0.35), rng.uniform(0.3, 0.8), struck(0.2, rng.uniform(2600, 4600), GLASS, 0.03))
             for _ in range(7)]
    return mix(0.6, (0, 0.5, cloth(rng, 0.4)), *parts)


MORE_ACTIONS: dict[str, Recipe] = {
    **{f"step.{name}_{i}": recipe for name, recipe in SURFACES.items() for i in range(1, 5)},
    # Moving
    "traversal.vault_1": lambda r: mix(0.55, (0, 1, grab(r)), (0.1, 0.5, whoosh(r, 0.3, 200, 2000)), (0.34, 0.7, step(r, 1.4))),
    "traversal.vault_2": lambda r: mix(0.6, (0, 1, grab(r)), (0.12, 0.6, cloth(r, 0.3)), (0.38, 0.8, step(r, 1.5))),
    "traversal.slide_1": lambda r: slide(r, 0.7),
    "traversal.slide_2": lambda r: slide(r, 0.8),
    "traversal.roll_1": lambda r: mix(0.6, (0, 0.8, landing(r, 1.0)), (0.12, 0.8, cloth(r, 0.4))),
    "traversal.roll_2": lambda r: mix(0.65, (0, 0.9, landing(r, 1.1)), (0.15, 0.8, cloth(r, 0.45))),
    "traversal.climb_1": grab,
    "traversal.climb_2": grab,
    "traversal.climb_3": lambda r: mix(0.5, (0, 0.9, grab(r)), (0.12, 0.4, step(r, 0.8))),
    "traversal.mantle_1": lambda r: mix(0.8, (0, 0.9, grab(r)), (0.1, 0.25, grunt(r, 130, 105, 0.3, 0.8)), (0.45, 0.8, step(r, 1.3))),
    "traversal.mantle_2": lambda r: mix(0.75, (0, 0.9, grab(r)), (0.15, 0.6, cloth(r, 0.4)), (0.45, 0.8, step(r, 1.4))),
    "traversal.jump_1": lambda r: mix(0.4, (0, 0.9, step(r, 1.6)), (0.05, 0.6, whoosh(r, 0.3, 250, 2200))),
    "traversal.jump_2": lambda r: mix(0.4, (0, 0.9, step(r, 1.7)), (0.06, 0.5, cloth(r, 0.3))),
    "traversal.zipline": zipline,
    "traversal.drop_1": lambda r: landing(r, 1.3),
    "traversal.drop_2": lambda r: landing(r, 1.5),
    "traversal.grapple_1": partial(grapple, lands=True),
    "traversal.grapple_2": partial(grapple, lands=False),
    "player.hurt_3": lambda r: grunt(r, 190, 125, 0.36, 0.4),
    "player.hurt_4": lambda r: grunt(r, 165, 95, 0.26, 0.3),
    "player.winded": lambda r: mix(1.5, *[(i * 0.5, 0.8, noise(r, 0.42, 500, 3200) * curve(0.42, (0, 0), (0.15, 1), (0.42, 0))) for i in range(3)]),
    # Fighting
    "combat.swing_3": lambda r: whoosh(r, 0.28, 350, 3400),
    "combat.block_2": lambda r: mix(0.5, (0, 0.8, struck(0.45, 440, METAL, 0.06)), (0, 0.8, hit(r, 1, 0.6, 0))),
    "combat.block_3": lambda r: mix(0.4, (0, 0.9, knock(r, 230, 0.03)), (0, 0.8, hit(r, 1, 0.7, 0))),
    "combat.hit_blunt_3": lambda r: hit(r, 1.2, 0.55, 0.5),
    "combat.hit_blade_2": slice_hit,
    "combat.hit_blade_3": slice_hit,
    "combat.hit_fire_2": burning_hit,
    "combat.hit_shock_2": zap,
    "combat.takedown_1": takedown,
    "combat.takedown_2": takedown,
    "weapon.pistol_2": lambda r: shot(r, 0.7, 1.1, 0.75, 0.1),
    "weapon.shotgun_2": lambda r: shot(r, 1.1, 0.8, 1.7, 0.18),
    "weapon.rifle_2": lambda r: shot(r, 1.2, 1.3, 1.3, 0.22),
    "weapon.crossbow_2": lambda r: mix(0.4, (0, 0.8, struck(0.35, 155, WOOD, 0.045)), (0.01, 0.6, whoosh(r, 0.2, 900, 6500))),
    "weapon.reload_pistol": lambda r: reload(r, (0, 900, "click"), (0.35, 620, "shell"), (0.75, 1150, "slide")),
    "weapon.reload_shotgun": lambda r: reload(r, (0, 330, "shell"), (0.36, 350, "shell"), (0.72, 340, "shell"), (1.1, 520, "slide")),
    "weapon.reload_rifle": lambda r: reload(r, (0, 700, "slide"), (0.5, 420, "shell"), (0.95, 860, "slide")),
    "weapon.reload_crossbow": lambda r: reload(r, (0, 380, "string"), (0.8, 900, "click")),
    "weapon.reload_flare_gun": lambda r: reload(r, (0, 560, "click"), (0.4, 260, "shell"), (0.8, 640, "click")),
    "weapon.uv_flare": lambda r: mix(1.4, (0, 0.6, click(r, 1700)), (0.05, 0.8, noise(r, 1.3, 2600, 11000) * decay(1.3, 0.4, 0.08)), (0.05, 0.3, sweep(1.2, 300, 1250) * decay(1.2, 0.3, 0.1))),
    "weapon.petrol_bomb": lambda r: mix(1.6, (0, 0.8, shatter(r, 0.7, 12)), (0.08, 1.1, noise(r, 1.4, 60, 1900) * decay(1.4, 0.3, 0.09))),
    # Finding and opening
    "loot.lock_pin_1": lambda r: click(r, 2400, 0.005),
    "loot.lock_pin_2": lambda r: click(r, 2750, 0.005),
    "loot.lock_pin_3": lambda r: click(r, 3050, 0.005),
    "loot.lock_slip_1": lambda r: mix(0.3, (0, 1, click(r, 760, 0.02)), (0.03, 0.4, creak(r, 0.2, 90, 40))),
    "loot.lock_slip_2": lambda r: mix(0.3, (0, 1, click(r, 640, 0.02)), (0.03, 0.4, creak(r, 0.2, 110, 50))),
    "loot.lock_open": lambda r: mix(0.5, (0, 0.6, click(r, 2100)), (0.08, 1, click(r, 520, 0.03)), (0.12, 0.6, knock(r, 190, 0.02))),
    "items.search_2": lambda r: mix(1.4, (0, 1, rustle(r, 1.4, 350, 4500, 7)), (0.5, 0.3, knock(r, 320, 0.01)), (1.0, 0.25, click(r, 900))),
    "items.search_3": lambda r: mix(1.4, (0, 1, rustle(r, 1.4, 500, 6000, 10)), (0.3, 0.25, click(r, 1300)), (0.8, 0.3, knock(r, 270, 0.01))),
    "loot.search_loud_1": lambda r: mix(1.0, (0, 0.8, rustle(r, 0.9, 300, 5000, 9)), (0.15, 0.9, knock(r, 160, 0.03)), (0.55, 0.7, struck(0.4, 420, METAL, 0.05))),
    "loot.search_loud_2": lambda r: mix(1.0, (0, 0.8, rustle(r, 0.9, 300, 5000, 9)), (0.1, 0.8, struck(0.4, 360, METAL, 0.06)), (0.5, 0.9, knock(r, 140, 0.03))),
    "items.pickup_2": lambda r: mix(0.3, (0, 1, rustle(r, 0.25, 450, 4500, 22)), (0.1, 0.4, knock(r, 300, 0.01))),
    "items.pickup_3": lambda r: mix(0.32, (0, 1, rustle(r, 0.28, 600, 5500, 28)), (0.14, 0.3, click(r, 1100))),
    "items.drop_2": lambda r: mix(0.4, (0, 1, knock(r, 130, 0.025)), (0.06, 0.4, rustle(r, 0.25, 400, 3500, 22))),
    "items.equip_2": lambda r: mix(0.4, (0, 1, rustle(r, 0.3, 600, 5500, 18)), (0.2, 0.5, click(r, 720))),
    "trade.deal": coins,
    # Making and building
    "crafting.start": saw,
    "crafting.done": lambda r: mix(1.0, (0, 0.9, hammer(r, 2)), (0.6, 0.6, cloth(r, 0.35))),
    "hideout.hammer_1": partial(hammer, blows=3),
    "hideout.hammer_2": partial(hammer, blows=3),
    "hideout.hammer_3": partial(hammer, blows=4),
    "hideout.board_hit_1": lambda r: mix(0.6, (0, 1.1, knock(r, 105, 0.05)), (0.02, 0.4, creak(r, 0.4, 40, 20))),
    "hideout.board_hit_2": lambda r: mix(0.6, (0, 1.1, knock(r, 92, 0.05)), (0.03, 0.5, crackle(r, 0.4, 50, 0.004) * decay(0.4, 0.08))),
    "hideout.generator_start": lambda r: engine(r, 7, 24, 2.4, 3),
    "hideout.generator_stop": lambda r: engine(r, 24, 3, 1.8, 0),
    "hideout.refuel": lambda r: pour(r, 2.0),
    "hideout.claimed": lambda r: mix(1.6, (0, 0.9, knock(r, 85, 0.06)), (0.25, 0.8, click(r, 480, 0.03)), (0.6, 0.35, struck(1.0, 196, [1, 1.5, 2.0], 0.3))),
    "trap.spikes": lambda r: mix(0.6, (0, 0.7, knock(r, 210, 0.02)), (0.02, 1, slice_hit(r)), (0.05, 0.5, hit(r, 0.8, 0.3, 1.0))),
    "trap.jaws": lambda r: mix(1.0, (0, 1, struck(0.9, 330, METAL, 0.12)), (0, 0.9, knock(r, 130, 0.03)), (0.01, 0.7, hit(r, 1.0, 0.8, 0.8))),
    "trap.shock": lambda r: mix(0.9, (0, 0.6, click(r, 1200, 0.02)), (0.01, 1, zap(r)), (0.3, 0.5, zap(r))),
    "trap.fire": lambda r: mix(1.8, (0, 0.6, click(r, 900)), (0.05, 1.1, noise(r, 1.6, 50, 1700) * decay(1.6, 0.35, 0.06)), (0.1, 0.4, crackle(r, 1.5, 50, 0.004) * decay(1.5, 0.4))),
    "trap.rearm": lambda r: mix(0.9, (0, 0.8, creak(r, 0.5, 60, 25)), (0.55, 1, click(r, 560, 0.03))),
}
