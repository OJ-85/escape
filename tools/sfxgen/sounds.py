"""The recipes of all generated sound effects. The key is the asset ID without `sfx.`."""

from collections.abc import Callable
from functools import partial

import numpy as np
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix, mix_loop, noise, resonant, space, struck,
    sweep, times, tone, unit, wobble,
)

Rng = np.random.Generator
Recipe = Callable[[Rng], np.ndarray]

METAL = [1.0, 2.32, 3.17, 4.61, 6.13, 8.4]
WOOD = [1.0, 1.58, 2.41, 3.3]
GLASS = [1.0, 1.72, 2.63, 3.91, 5.2]


def thump(seconds: float, start: float, end: float, half: float) -> np.ndarray:
    return sweep(seconds, start, end) * decay(seconds, half)


def step(rng: Rng, weight: float) -> np.ndarray:
    pitch = rng.uniform(0.9, 1.1)
    heel = thump(0.2, 130 * pitch, 55, 0.02) * weight
    scuff = noise(rng, 0.2, 500 * pitch, 3800) * curve(0.2, (0, 0), (0.03, 1), (0.13, 0))
    grit = noise(rng, 0.2, 1800, 7000) * decay(0.2, 0.012)
    return mix(0.22, (0, 1, heel), (0.004, 0.35, grit), (0.02, 0.3, scuff))


def shuffle(rng: Rng) -> np.ndarray:
    """A foot that is dragged more than lifted."""
    drag = noise(rng, 0.42, 300, 2600) * curve(0.42, (0, 0), (0.12, 0.7), (0.24, 1), (0.42, 0))
    return mix(0.5, (0, 0.55, drag), (0.24, 0.8, step(rng, 1.3)))


def bare_step(rng: Rng) -> np.ndarray:
    """Quick and light: skin on concrete."""
    slap = noise(rng, 0.12, 700, 5200) * decay(0.12, 0.014)
    return mix(0.2, (0, 0.9, slap), (0, 0.8, thump(0.16, 170, 80, 0.018)))


def whoosh(rng: Rng, seconds: float, low: float, high: float) -> np.ndarray:
    middle = seconds * 0.45
    swell = curve(seconds, (0, 0), (middle, 1), (seconds, 0)) ** 2
    dark = noise(rng, seconds, low, high * 0.5)
    bright = noise(rng, seconds, low * 2, high) * swell
    return (dark + bright) * swell


def hit(rng: Rng, body: float, crack: float, wet: float) -> np.ndarray:
    return mix(
        0.4,
        (0, body, thump(0.35, 170, 48, 0.045)),
        (0, crack, noise(rng, 0.2, 900, 6000) * decay(0.2, 0.012)),
        (0.012, wet, noise(rng, 0.3, 250, 1600) * decay(0.3, 0.035, 0.01)),
    )


def slice_hit(rng: Rng) -> np.ndarray:
    ring = struck(0.4, 2300, METAL[:4], 0.03)
    return mix(
        0.45,
        (0, 0.7, whoosh(rng, 0.12, 1500, 9000)),
        (0.04, 0.2, ring),
        (0.045, 0.8, hit(rng, 0.4, 0.3, 1.0)),
    )


def burning_hit(rng: Rng) -> np.ndarray:
    roar = noise(rng, 0.7, 150, 2500) * decay(0.7, 0.12, 0.04)
    return mix(0.75, (0, 1, roar), (0, 0.5, crackle(rng, 0.7, 60, 0.004) * decay(0.7, 0.2)))


def zap(rng: Rng) -> np.ndarray:
    buzz = tone(120 + 60 * wobble(rng, 0.45, 40), "saw")
    gate = (wobble(rng, 0.45, 90) > -0.1).astype(float)
    return filtered(buzz * gate + noise(rng, 0.45, 3000) * gate, 200, 9000) * decay(0.45, 0.12)


def voice(
    rng: Rng, seconds: float, pitch: list[tuple[float, float]], loud: list[tuple[float, float]],
    mouth: list[tuple[float, float, float]], rough: float, breath: float,
) -> np.ndarray:
    """A throat: a jittery buzz and breath, shaped by the resonances of a mouth."""
    drift = 1 + 0.06 * wobble(rng, seconds, 9) + 0.05 * rough * wobble(rng, seconds, 70)
    hertz = curve(seconds, *pitch) * drift
    buzz = tone(hertz, "saw") * (1 - 0.5 * rough + 0.5 * rough * tone(hertz * 0.5))
    rattle = 1 + rough * wobble(rng, seconds, 38)
    throat = unit(buzz * rattle) + breath * noise(rng, seconds, 300, 6000)
    return drive(resonant(throat, mouth), 1 + 2 * rough) * curve(seconds, *loud)


HUSK = [(420, 160, 1.0), (980, 220, 0.6), (2300, 500, 0.25)]
SPRINTER = [(780, 220, 1.0), (1650, 350, 0.9), (3100, 700, 0.6)]
HUMAN = [(620, 180, 1.0), (1150, 220, 0.6), (2600, 500, 0.3)]


def grunt(rng: Rng, start: float, end: float, seconds: float, breath: float) -> np.ndarray:
    loud = [(0, 0), (0.02, 1), (seconds * 0.4, 0.6), (seconds, 0)]
    return voice(rng, seconds, [(0, start), (seconds, end)], loud, HUMAN, 0.3, breath)


def shot(rng: Rng, seconds: float, crack: float, boom: float, tail: float) -> np.ndarray:
    blast = noise(rng, seconds, 60, 9000) * decay(seconds, 0.018 * boom, 0.0005)
    body = thump(seconds, 140, 32, 0.06 * boom)
    echo = noise(rng, seconds, 80, 1400) * decay(seconds, tail, 0.03)
    snap = noise(rng, 0.03, 2500) * decay(0.03, 0.004, 0.0003)
    return drive(mix(seconds, (0, 1, blast), (0, boom, body), (0.02, 0.3, echo), (0, crack, snap)), 2.2)


def click(rng: Rng, pitch: float, half: float = 0.008) -> np.ndarray:
    return mix(
        0.1,
        (0, 0.6, struck(0.1, pitch, METAL[:3], half)),
        (0, 0.5, noise(rng, 0.03, 1500, 9000) * decay(0.03, 0.004, 0.0005)),
    )


def clicks(rng: Rng, seconds: float, *parts: tuple[float, float]) -> np.ndarray:
    return mix(seconds, *[(start, 1, click(rng, pitch)) for start, pitch in parts])


def rustle(rng: Rng, seconds: float, low: float, high: float, bursts: float) -> np.ndarray:
    flutter = np.clip(wobble(rng, seconds, bursts) + 0.3, 0.06, 1)
    edge = curve(seconds, (0, 0), (0.02, 1), (seconds * 0.7, 0.8), (seconds, 0))
    return noise(rng, seconds, low, high) * flutter * edge


def creak(rng: Rng, seconds: float, start: float, end: float) -> np.ndarray:
    """Stick and slip: a string of small knocks whose rate rises and falls."""
    rate = np.geomspace(start, end, round(seconds * RATE)) * (1 + 0.3 * wobble(rng, seconds, 5))
    ticks = np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0) * rng.uniform(0.5, 1.0)
    ring = resonant(ticks, [(430, 60, 1), (960, 90, 0.8), (1900, 160, 0.5), (3300, 300, 0.2)])
    return unit(ring) * curve(seconds, (0, 0), (0.05, 1), (seconds * 0.7, 0.8), (seconds, 0))


def shatter(rng: Rng, seconds: float, shards: int) -> np.ndarray:
    parts = [(0, 0.8, noise(rng, 0.15, 2000, 12000) * decay(0.15, 0.015, 0.0005))]
    for _ in range(shards):
        start = min(rng.exponential(0.13), seconds - 0.15)
        ring = struck(0.3, rng.uniform(1800, 5200), GLASS, rng.uniform(0.015, 0.06))
        parts.append((start, rng.uniform(0.1, 0.4), ring))
    return mix(seconds, *parts)


def knock(rng: Rng, pitch: float, half: float) -> np.ndarray:
    return mix(
        0.4,
        (0, 1, struck(0.35, pitch, WOOD, half)),
        (0, 0.4, noise(rng, 0.1, 300, 3000) * decay(0.1, 0.01)),
    )


def door(rng: Rng) -> np.ndarray:
    return mix(0.75, (0, 0.6, click(rng, 700)), (0.06, 0.5, creak(rng, 0.5, 25, 60)),
               (0.5, 1, knock(rng, 95, 0.03)))


def door_kick(rng: Rng) -> np.ndarray:
    splinter = crackle(rng, 0.5, 70, 0.003) * decay(0.5, 0.08)
    return mix(0.8, (0, 1.2, thump(0.6, 130, 38, 0.07)), (0, 0.8, knock(rng, 120, 0.05)),
               (0.02, 0.5, splinter), (0.08, 0.3, struck(0.6, 310, METAL, 0.09)))


def blips(seconds: float, half: float, *parts: tuple[float, float]) -> np.ndarray:
    """Soft interface notes, given as start time and pitch."""
    notes = [(s, 1, struck(seconds, p, [1, 2.01, 3.02], half, 1.5)) for s, p in parts]
    return filtered(mix(seconds, *notes), 0, 3500)


def gulp(rng: Rng) -> np.ndarray:
    parts = []
    for index in range(3):
        bubble = sweep(0.12, 190, 420) * curve(0.12, (0, 0), (0.04, 1), (0.12, 0))
        parts.append((index * 0.3, 0.8, bubble))
        parts.append((index * 0.3, 0.2, rustle(rng, 0.2, 400, 2500, 30)))
    return mix(0.95, *parts)


def chew(rng: Rng) -> np.ndarray:
    bites = [(i * 0.28, 1 - i * 0.2, crackle(rng, 0.16, 160, 0.003) * decay(0.16, 0.04))
             for i in range(3)]
    return filtered(mix(0.9, *bites), 300, 4500)


def generator(rng: Rng) -> np.ndarray:
    """A whole number of turns, so it loops."""
    t = times(6.0)
    beat = 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 12 * t))
    hum = sum(np.sin(2 * np.pi * 24 * k * t + k * k) / k for k in range(1, 14))
    rattle = noise(rng, 6.0, 700, 3500) * beat**3
    return unit(hum) * beat + 0.25 * rattle


def fire(rng: Rng) -> np.ndarray:
    bed = noise(rng, 4.0, 60, 700) * (0.7 + 0.3 * wobble(rng, 4.0, 4))
    return 0.6 * bed + 0.7 * filtered(crackle(rng, 4.0, 14, 0.002), 700)


def wind(rng: Rng) -> np.ndarray:
    gusts = 0.55 + 0.45 * wobble(rng, 16.0, 0.35)
    low = noise(rng, 16.0, 70, 420)
    whistle = resonant(rng.standard_normal(len(low)), [(640, 60, 1), (890, 90, 0.5)])
    return low * gusts + 0.25 * unit(whistle) * gusts**3


def night(rng: Rng) -> np.ndarray:
    air = 0.35 * noise(rng, 16.0, 60, 260) * (0.7 + 0.3 * wobble(rng, 16.0, 0.3))
    chirps = []
    for pitch, period, gain in ((4150, 0.8, 0.1), (3720, 1.0, 0.06)):
        for index in range(round(16.0 / period)):
            if rng.random() < 0.75:
                pulse = np.maximum(np.sin(2 * np.pi * 28 * times(0.25)), 0) ** 2
                chirps.append((index * period, gain, tone(np.full(len(pulse), pitch)) * pulse))
    return air + mix_loop(16.0, *chirps)


def interior(rng: Rng) -> np.ndarray:
    t = times(12.0)
    hum = np.sin(2 * np.pi * 60 * t) + 0.4 * np.sin(2 * np.pi * 120 * t)
    air = noise(rng, 12.0, 40, 220)
    ticks = [(s, 0.25, filtered(knock(rng, 380, 0.01), 200)) for s in rng.uniform(0, 12, 4)]
    # The draught through a house with broken windows, and grit that falls inside the walls.
    draught = noise(rng, 12.0, 700, 5200) * (0.5 + 0.5 * wobble(rng, 12.0, 0.5))
    grit = [(s, 0.12, noise(rng, 0.3, 1800, 6500) * decay(0.3, 0.05)) for s in rng.uniform(0, 12, 5)]
    return 0.12 * hum + 0.45 * air + 0.16 * draught + mix_loop(12.0, *ticks, *grit)


def sewer(rng: Rng) -> np.ndarray:
    flow = noise(rng, 12.0, 250, 1300) * (0.6 + 0.2 * wobble(rng, 12.0, 3))
    drops = []
    for start in rng.uniform(0, 12, 18):
        pitch = rng.uniform(900, 2200)
        drip = sweep(0.08, pitch, pitch * 1.7) * decay(0.08, 0.012)
        drops.append((start, rng.uniform(0.3, 0.9), drip))
    return 0.18 * flow + space(rng, mix_loop(12.0, *drops), 0.35, 0.6)


def rain(rng: Rng) -> np.ndarray:
    return 0.5 * noise(rng, 8.0, 900, 9000) + 0.8 * filtered(crackle(rng, 8.0, 90, 0.002), 600, 7000)


def thunder(rng: Rng) -> np.ndarray:
    rolls = curve(4.5, (0, 0), (0.05, 1), (0.5, 0.45), (0.9, 0.8), (1.8, 0.3), (2.3, 0.45), (4.5, 0))
    return noise(rng, 4.5, 25, 260) * rolls * (0.75 + 0.25 * wobble(rng, 4.5, 8))


def distant(rng: Rng, signal: np.ndarray, seconds: float) -> np.ndarray:
    return filtered(space(rng, mix(seconds, (0, 1, signal)), 0.5, 0.75), 150, 1500)


def scream(rng: Rng) -> np.ndarray:
    pitch = [(0, 380), (0.3, 760), (1.0, 690), (1.6, 330)]
    loud = [(0, 0), (0.15, 1), (1.0, 0.8), (1.6, 0)]
    return distant(rng, voice(rng, 1.6, pitch, loud, SPRINTER, 0.5, 0.3), 4.0)


def siren(rng: Rng) -> np.ndarray:
    pitch = curve(6.0, (0, 210), (2.2, 520), (3.8, 520), (6.0, 200))
    horn = filtered(tone(pitch, "square"), 200, 1500)
    return distant(rng, horn * curve(6.0, (0, 0), (0.8, 1), (4.5, 1), (6.0, 0)), 7.5)


def static(rng: Rng) -> np.ndarray:
    gate = 0.35 + 0.65 * (wobble(rng, 3.0, 12) > 0.05)
    whine = 0.12 * tone(1400 + 500 * wobble(rng, 3.0, 2))
    return filtered(noise(rng, 3.0, 500, 3500) * gate + whine, 400, 3200)


def radio_speech(rng: Rng) -> np.ndarray:
    """Syllables without words, squeezed through a small speaker."""
    parts, start = [], 0.05
    while start < 1.75:
        length = rng.uniform(0.09, 0.2)
        mouth = [(rng.uniform(350, 800), 150, 1), (rng.uniform(900, 2200), 250, 0.7)]
        pitch = rng.uniform(95, 135)
        loud = [(0, 0), (0.02, 1), (length, 0)]
        parts.append((start, 1, voice(rng, length, [(0, pitch), (length, pitch)], loud, mouth, 0.1, 0.2)))
        start += length + rng.uniform(0.01, 0.08)
    talk = drive(filtered(mix(2.0, *parts), 450, 2800, 4), 3)
    return (talk + 0.1 * noise(rng, 2.0, 500, 3000)) * curve(2.0, (0, 0), (0.02, 1), (1.95, 1), (2, 0))


def heartbeat(_rng: Rng) -> np.ndarray:
    beat = thump(0.3, 75, 38, 0.05)
    return mix(1.0, (0, 1, beat), (0.26, 0.7, beat))


def firecracker(rng: Rng) -> np.ndarray:
    pops = [(i * 0.09 + rng.uniform(0, 0.05), rng.uniform(0.6, 1), shot(rng, 0.25, 1, 0.3, 0.03))
            for i in range(9)]
    return mix(1.1, *pops)


def explosion(rng: Rng) -> np.ndarray:
    debris = crackle(rng, 1.8, 35, 0.003) * curve(1.8, (0, 0), (0.2, 1), (1.8, 0))
    return mix(2.4, (0, 1, shot(rng, 2.2, 0.8, 2.5, 0.3)), (0.15, 0.25, debris))


ONE_SHOTS: dict[str, Recipe] = {
    # The player's body
    **{f"player.step_{i}": partial(step, weight=1.0) for i in range(1, 5)},
    **{f"player.run_{i}": partial(step, weight=1.8) for i in range(1, 5)},
    "player.dodge": lambda r: mix(0.4, (0, 1, whoosh(r, 0.3, 200, 2200)), (0.2, 0.6, step(r, 1.5))),
    "player.hurt_1": lambda r: grunt(r, 175, 105, 0.32, 0.3),
    "player.hurt_2": lambda r: grunt(r, 205, 120, 0.28, 0.3),
    "player.death": lambda r: grunt(r, 170, 60, 1.2, 0.6),
    "player.heartbeat": heartbeat,
    # Combat
    "combat.swing_1": lambda r: whoosh(r, 0.26, 300, 3000),
    "combat.swing_2": lambda r: whoosh(r, 0.3, 250, 2500),
    "combat.block": lambda r: mix(
        0.5, (0, 0.8, struck(0.45, 520, METAL, 0.05)), (0, 0.8, hit(r, 1, 0.6, 0))),
    "combat.hit_blunt_1": lambda r: hit(r, 1.0, 0.45, 0.4),
    "combat.hit_blunt_2": lambda r: hit(r, 1.1, 0.35, 0.6),
    "combat.hit_blade": slice_hit,
    "combat.hit_fire": burning_hit,
    "combat.hit_shock": zap,
    # Infected
    "infected.husk_notice": lambda r: voice(
        r, 1.3, [(0, 68), (0.5, 96), (1.3, 58)], [(0, 0), (0.2, 1), (0.9, 0.8), (1.3, 0)],
        HUSK, 0.8, 0.35),
    "infected.husk_attack": lambda r: voice(
        r, 0.6, [(0, 85), (0.15, 130), (0.6, 70)], [(0, 0), (0.06, 1), (0.6, 0)], HUSK, 0.9, 0.5),
    "infected.husk_hurt": lambda r: voice(
        r, 0.4, [(0, 125), (0.4, 70)], [(0, 0), (0.02, 1), (0.4, 0)], HUSK, 0.7, 0.3),
    "infected.husk_death": lambda r: voice(
        r, 1.7, [(0, 110), (1.7, 38)], [(0, 0), (0.03, 1), (0.8, 0.5), (1.7, 0)], HUSK, 0.9, 0.7),
    **{f"infected.husk_step_{i}": shuffle for i in range(1, 4)},
    **{f"infected.sprinter_step_{i}": bare_step for i in range(1, 4)},
    "infected.sprinter_notice": lambda r: voice(
        r, 0.95, [(0, 240), (0.2, 520), (0.95, 380)], [(0, 0), (0.05, 1), (0.6, 0.9), (0.95, 0)],
        SPRINTER, 0.7, 0.3),
    "infected.sprinter_attack": lambda r: voice(
        r, 0.42, [(0, 330), (0.42, 210)], [(0, 0), (0.03, 1), (0.42, 0)], SPRINTER, 0.9, 0.5),
    "infected.sprinter_hurt": lambda r: voice(
        r, 0.28, [(0, 460), (0.28, 280)], [(0, 0), (0.01, 1), (0.28, 0)], SPRINTER, 0.5, 0.3),
    "infected.sprinter_death": lambda r: voice(
        r, 1.2, [(0, 480), (1.2, 90)], [(0, 0), (0.02, 1), (0.5, 0.6), (1.2, 0)],
        SPRINTER, 0.8, 0.6),
    # Weapons
    "weapon.pistol": lambda r: shot(r, 0.7, 1.0, 0.8, 0.09),
    "weapon.shotgun": lambda r: shot(r, 1.1, 0.7, 1.8, 0.16),
    "weapon.rifle": lambda r: shot(r, 1.2, 1.4, 1.2, 0.2),
    "weapon.crossbow": lambda r: mix(
        0.4, (0, 0.8, struck(0.35, 170, WOOD, 0.04)), (0.01, 0.6, whoosh(r, 0.2, 800, 6000))),
    "weapon.flare": lambda r: mix(
        1.2, (0, 0.6, shot(r, 0.4, 0.3, 0.8, 0.05)),
        (0.05, 0.7, noise(r, 1.1, 1200, 9000) * decay(1.1, 0.25, 0.05))),
    "weapon.dry": lambda r: click(r, 1500, 0.006),
    "weapon.reload": lambda r: clicks(r, 0.8, (0, 900), (0.32, 700), (0.6, 1300), (0.66, 1000)),
    "weapon.firecrackers": firecracker,
    "weapon.explosion": explosion,
    # The world
    "world.door": door,
    "world.door_break": door_kick,
    "world.glass": lambda r: shatter(r, 1.1, 26),
    "world.bottle": lambda r: shatter(r, 0.7, 12),
    "world.locked": lambda r: clicks(r, 0.35, (0, 620), (0.09, 560), (0.2, 640)),
    "world.creak": lambda r: creak(r, 1.6, 14, 45),
    "world.metal_groan": lambda r: distant(r, creak(r, 2.0, 40, 22), 3.5),
    "world.switch": lambda r: clicks(r, 0.15, (0, 1800), (0.03, 1100)),
    "world.thunder": thunder,
    "world.distant_scream": scream,
    "world.distant_siren": siren,
    # Items
    "items.pickup": lambda r: mix(
        0.3, (0, 1, rustle(r, 0.25, 500, 5000, 25)), (0.12, 0.4, knock(r, 260, 0.01))),
    "items.drop": lambda r: mix(
        0.35, (0, 1, knock(r, 150, 0.02)), (0.05, 0.4, rustle(r, 0.2, 400, 4000, 25))),
    "items.equip": lambda r: mix(
        0.35, (0, 1, rustle(r, 0.25, 700, 6000, 20)), (0.18, 0.5, click(r, 850))),
    "items.use": lambda r: rustle(r, 0.6, 800, 7000, 12),
    "items.eat": chew,
    "items.drink": gulp,
    "items.container": lambda r: mix(
        0.6, (0, 0.6, creak(r, 0.35, 30, 80)), (0.3, 0.8, knock(r, 180, 0.02))),
    "items.search": lambda r: rustle(r, 1.4, 400, 5000, 8),
    # Interface
    "ui.move": lambda r: blips(0.08, 0.012, (0, 520)),
    "ui.accept": lambda r: blips(0.25, 0.035, (0, 440), (0.06, 660)),
    "ui.back": lambda r: blips(0.25, 0.035, (0, 440), (0.06, 294)),
    "ui.error": lambda r: blips(0.3, 0.04, (0, 185), (0.1, 175)),
    "ui.toast": lambda r: blips(0.5, 0.08, (0, 587), (0.09, 880)),
    "ui.open": lambda r: 0.6 * rustle(r, 0.25, 900, 6000, 15),
    # Radio
    "radio.static": static,
    "radio.speech": radio_speech,
}

LOOPS: dict[str, Recipe] = {
    "world.generator": generator,
    "world.fire": fire,
    "ambience.wind": wind,
    "ambience.night": night,
    "ambience.interior": interior,
    "ambience.sewer": sewer,
    "ambience.rain": rain,
}
