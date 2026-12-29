"""Things that borrowed a sound from something else until now: weapons by weight, items by what
they are, machines of The Stacks, more ground to walk on, and the screens."""

from functools import partial

import numpy as np
from sounds import (
    METAL, WOOD, Recipe, Rng, chew, click, clicks, creak, gulp, hit, knock, radio_speech, rustle, shatter, shot, static,
    thump, whoosh, zap,
)
from sounds_infected import splash
from sounds_places import bell, hum_stop
from synth import crackle, curve, decay, drive, filtered, mix, noise, struck, sweep, times, tone, unit, wobble

RADIO = (420, 2700)


def heavy_swing(rng: Rng) -> np.ndarray:
    return mix(0.5, (0, 1, whoosh(rng, 0.45, 120, 1500)), (0.05, 0.4, noise(rng, 0.3, 60, 300) * curve(0.3, (0, 0), (0.15, 1), (0.3, 0))))


def quick_swing(rng: Rng) -> np.ndarray:
    return whoosh(rng, 0.15, 900, 7000)


def heavy_hit(rng: Rng) -> np.ndarray:
    bone = crackle(rng, 0.2, 120, 0.004) * decay(0.2, 0.05)
    return mix(0.7, (0, 1.2, thump(0.6, 130, 34, 0.08)), (0, 0.9, hit(rng, 1.2, 0.6, 0.8)), (0.015, 0.7, bone))


def stab(rng: Rng) -> np.ndarray:
    return mix(0.4, (0, 0.7, hit(rng, 0.5, 0.2, 1.2)), (0.02, 0.6, splash(rng, 0.25)), (0, 0.3, noise(rng, 0.05, 2500, 9000) * decay(0.05, 0.008)))


def steel_hit(rng: Rng) -> np.ndarray:
    pitch = rng.uniform(420, 640)
    return mix(0.7, (0, 1, struck(0.65, pitch, METAL, 0.09)), (0, 0.8, hit(rng, 0.8, 1.0, 0)), (0.02, 0.2, crackle(rng, 0.3, 60, 0.003)))


def muffled_shot(rng: Rng) -> np.ndarray:
    return mix(0.45, (0, 1, noise(rng, 0.25, 250, 3200) * decay(0.25, 0.022, 0.001)), (0, 0.8, thump(0.3, 170, 60, 0.03)), (0.05, 0.35, click(rng, 1250)))


def tear(rng: Rng, seconds: float) -> np.ndarray:
    return noise(rng, seconds, 1500, 8000) * np.clip(wobble(rng, seconds, 45) + 0.4, 0, 1) * curve(seconds, (0, 0), (0.03, 0.6), (seconds * 0.8, 1), (seconds, 0))


def pills(rng: Rng, count: int) -> np.ndarray:
    parts = [(at, rng.uniform(0.4, 1), struck(0.08, rng.uniform(1700, 2900), [1, 1.8], 0.008)) for at in np.sort(rng.uniform(0, 0.45, count))]
    return mix(1.0, *parts, (0.5, 0.6, click(rng, 900)), (0.7, 0.4, gulp(rng)[:12000]))


def injector(rng: Rng) -> np.ndarray:
    return mix(1.0, (0, 0.7, click(rng, 1900)), (0.25, 1, click(rng, 700, 0.02)), (0.27, 0.6, noise(rng, 0.45, 2500, 9000) * decay(0.45, 0.12, 0.02)), (0.35, 0.4, noise(rng, 0.5, 500, 3000) * curve(0.5, (0, 0), (0.3, 1), (0.5, 0))))


def soft_step(rng: Rng) -> np.ndarray:
    return mix(0.25, (0, 0.9, thump(0.2, 105, 50, 0.025)), (0.005, 0.35, noise(rng, 0.2, 250, 1500) * decay(0.2, 0.03, 0.01)))


def ash_step(rng: Rng) -> np.ndarray:
    crust = crackle(rng, 0.22, 110, 0.002) * decay(0.22, 0.06)
    return mix(0.3, (0, 0.7, soft_step(rng)), (0.01, 0.5, filtered(crust, 1200, 7000)), (0.02, 0.35, noise(rng, 0.22, 900, 3500) * decay(0.22, 0.05, 0.02)))


def door_close(rng: Rng, pitch: float) -> np.ndarray:
    return mix(0.7, (0, 0.35, creak(rng, 0.25, 50, 25)), (0.22, 1, knock(rng, pitch, 0.035)), (0.25, 0.6, click(rng, 620)))


def valve(rng: Rng) -> np.ndarray:
    turns = [(i * 0.34, 0.9, creak(rng, 0.28, 70, 38)) for i in range(3)]
    return mix(1.6, *turns, (1.05, 0.5, struck(0.5, 260, METAL, 0.08)))


def shutter(rng: Rng) -> np.ndarray:
    slats = [(i * 0.075, rng.uniform(0.5, 0.9), struck(0.15, rng.uniform(380, 520), METAL, 0.02)) for i in range(18)]
    return mix(2.0, *slats, (0, 0.4, filtered(tone(np.full(66150, 92.0), "saw"), 50, 900)), (1.4, 1, struck(0.6, 130, METAL, 0.1)))


def crane(rng: Rng) -> np.ndarray:
    motor = filtered(tone(curve(2.6, (0, 55), (0.5, 88), (2.2, 88), (2.6, 50)), "saw"), 50, 800)
    return mix(2.8, (0, 0.8, motor * curve(2.6, (0, 0), (0.3, 1), (2.3, 1), (2.6, 0))), (0.1, 0.5, creak(rng, 2.2, 14, 22)))


def dropped_load(rng: Rng) -> np.ndarray:
    debris = [(at, rng.uniform(0.3, 0.7), struck(0.6, rng.uniform(170, 520), METAL, 0.09)) for at in rng.uniform(0.05, 0.8, 9)]
    return mix(2.0, (0, 1.3, thump(1.0, 95, 26, 0.13)), (0, 1, struck(1.4, 92, METAL, 0.25)), *debris, (0, 0.6, noise(rng, 1.0, 80, 2000) * decay(1.0, 0.1)))


def breaker(rng: Rng, on: bool) -> np.ndarray:
    lever = mix(0.5, (0, 0.8, click(rng, 420, 0.03)), (0.06, 1, knock(rng, 210, 0.02)))
    if on:
        return mix(1.2, (0, 1, lever), (0.1, 0.4, tone(np.full(39690, 100.0), "saw") * curve(0.9, (0, 0), (0.2, 1), (0.9, 0))))
    return mix(1.4, (0, 1, lever), (0.04, 0.5, zap(rng)), (0.05, 0.6, hum_stop(rng)[:55000]))


def pipe_leak(rng: Rng) -> np.ndarray:
    """Even from end to end, so that it loops. Whistles, unlike the gas of a Bloater."""
    whistle = sum(np.sin(2 * np.pi * hertz * times(4.0)) for hertz in (2350.25, 3120.5))
    return noise(rng, 4.0, 1800, 9000) * (0.85 + 0.15 * wobble(rng, 4.0, 8)) + 0.06 * whistle


def numbers(rng: Rng) -> np.ndarray:
    """A station that counts to nobody."""
    parts = []
    for index in range(5):
        parts.append((index * 0.62, 0.9, unit(radio_speech(rng)[4000:18000]) * curve(14000 / 44100, (0, 0), (0.02, 1), (0.28, 1), (14000 / 44100, 0))))
    return filtered(mix(3.3, *parts, (0, 0.08, noise(rng, 3.3, 500, 3000))), *RADIO)


def jingle(rng: Rng) -> np.ndarray:
    tune = [(i * 0.19, 0.8, struck(0.9, hertz, [1, 2, 3], 0.2)) for i, hertz in enumerate((523, 659, 784, 659, 880, 784))]
    return drive(filtered(mix(2.2, *tune, (0, 0.05, static(rng)[:97000])), *RADIO), 1.8)


def notes(rng: Rng, *parts: tuple[float, float]) -> np.ndarray:
    return filtered(mix(0.4, *[(at, 1, struck(0.35, hertz, [1, 2.01], 0.03, 1.5)) for at, hertz in parts]), 0, 3000)


def many(name: str, count: int, recipe: Recipe) -> dict[str, Recipe]:
    return {f"{name}_{index}": recipe for index in range(1, count + 1)}


ONE_SHOTS: dict[str, Recipe] = {
    # Blows by weight and by what they meet
    **many("combat.swing_heavy", 3, heavy_swing),
    **many("combat.swing_quick", 3, quick_swing),
    **many("combat.hit_heavy", 3, heavy_hit),
    **many("combat.hit_pierce", 3, stab),
    **many("combat.hit_steel", 3, steel_hit),
    **many("weapon.throw", 2, lambda r: mix(0.4, (0, 0.8, whoosh(r, 0.32, 300, 2600)), (0, 0.4, rustle(r, 0.2, 600, 5000, 20)))),
    **many("weapon.muffled", 3, muffled_shot),
    "weapon.pistol_3": lambda r: shot(r, 0.7, 0.95, 0.85, 0.09),
    "weapon.shotgun_3": lambda r: shot(r, 1.1, 0.75, 1.9, 0.17),
    "weapon.rifle_3": lambda r: shot(r, 1.2, 1.5, 1.15, 0.21),
    # Items by what they are
    "items.bandage": lambda r: mix(1.4, (0, 1, tear(r, 0.4)), (0.5, 0.7, rustle(r, 0.8, 500, 4500, 7))),
    "items.kit": lambda r: mix(1.8, (0, 0.8, clicks(r, 0.3, (0, 900), (0.1, 1050))), (0.35, 0.8, rustle(r, 0.6, 600, 6000, 12)), (1.0, 0.9, tear(r, 0.35)), (1.4, 0.5, rustle(r, 0.35, 500, 4000, 9))),
    "items.pills": partial(pills, count=9),
    "items.injector": injector,
    "items.powder": lambda r: mix(1.0, (0, 0.9, tear(r, 0.25)), (0.35, 0.6, noise(r, 0.5, 2500, 9000) * decay(0.5, 0.12, 0.05))),
    "items.splint": lambda r: mix(1.3, (0, 0.8, knock(r, 300, 0.02)), (0.25, 0.7, knock(r, 270, 0.02)), (0.5, 0.9, tear(r, 0.5)), (1.0, 0.4, creak(r, 0.25, 60, 40))),
    "items.filter": lambda r: mix(1.2, (0, 0.9, creak(r, 0.35, 90, 120)), (0.45, 1, click(r, 640, 0.02)), (0.6, 0.6, noise(r, 0.55, 500, 2500) * curve(0.55, (0, 0), (0.3, 1), (0.55, 0)))),
    "items.paper": lambda r: mix(1.0, (0, 1, rustle(r, 0.5, 1200, 8000, 10)), (0.55, 0.7, rustle(r, 0.4, 1000, 7000, 13))),
    "items.flask": lambda r: mix(1.3, (0, 0.6, creak(r, 0.18, 110, 160)), (0.25, 1, gulp(r))),
    "items.can": lambda r: mix(1.6, (0, 0.9, struck(0.25, 900, METAL, 0.02)), (0.05, 0.6, tear(r, 0.35)), (0.6, 1, chew(r))),
    **many("items.crunch", 2, chew),
    # Doors
    **many("world.door_close", 3, partial(door_close, pitch=100)),
    "world.locked_2": lambda r: clicks(r, 0.4, (0, 560), (0.11, 600), (0.22, 540), (0.29, 620)),
    "world.glass_3": lambda r: shatter(r, 1.0, 20),
    "world.door_break_3": lambda r: mix(0.9, (0, 1.2, thump(0.6, 140, 40, 0.07)), (0, 0.8, knock(r, 130, 0.05)), (0.03, 0.7, crackle(r, 0.7, 90, 0.004) * decay(0.7, 0.12))),
    # The machines of The Stacks and of the line
    **many("industrial.valve", 2, valve),
    "industrial.shutter": shutter,
    "industrial.crane": crane,
    "industrial.crane_drop": dropped_load,
    "industrial.power_on": partial(breaker, on=True),
    "industrial.power_off": partial(breaker, on=False),
    "industrial.ignite": lambda r: mix(1.8, (0, 1, noise(r, 1.7, 40, 1500) * decay(1.7, 0.28, 0.12)), (0.05, 0.6, thump(0.9, 90, 30, 0.12))),
    # Ground
    **many("step.carpet", 4, soft_step),
    **many("step.ash", 4, ash_step),
    # Screens
    "ui.bag_open": lambda r: mix(0.5, (0, 0.8, tear(r, 0.18)), (0.15, 0.6, rustle(r, 0.3, 500, 4500, 14))),
    "ui.bag_close": lambda r: mix(0.4, (0, 0.6, rustle(r, 0.2, 500, 4000, 16)), (0.18, 0.8, tear(r, 0.15)[::-1].copy())),
    "ui.journal": lambda r: mix(0.6, (0, 0.6, knock(r, 260, 0.012)), (0.08, 1, rustle(r, 0.42, 1100, 7500, 8))),
    "ui.map_close": lambda r: rustle(r, 0.35, 700, 6000, 13),
    "ui.workbench": lambda r: mix(0.6, (0, 0.8, struck(0.35, 520, WOOD, 0.03)), (0.12, 0.6, struck(0.4, 730, METAL, 0.04))),
    "ui.pause": lambda r: notes(r, (0, 330), (0.05, 247)),
    "ui.resume": lambda r: notes(r, (0, 247), (0.05, 330)),
    "ui.trade": lambda r: mix(0.7, (0, 0.4, bell(0.7, 880, 0.12)), (0.1, 0.5, rustle(r, 0.3, 600, 5000, 14))),
    "ui.death": lambda r: mix(3.0, (0, 0.3, sweep(2.4, 98, 41, "saw") * decay(2.4, 0.6, 0.05)), (0, 1, thump(1.5, 80, 28, 0.3))),
    # Radio
    **{f"radio.speech_{index}": radio_speech for index in range(5, 9)},
    "radio.numbers": numbers,
    "radio.jingle": jingle,
}

LOOPS: dict[str, Recipe] = {"industrial.leak": pipe_leak}
