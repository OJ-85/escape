"""Voices beyond the first set: second takes for the infected, the Nightjar, the Drift, people of every faction, and the machines of the containment authority."""

from functools import partial

import numpy as np
from sounds import HUMAN, Recipe, Rng, click, clicks, distant, hit, shot, step, voice
from sounds import ONE_SHOTS as BASICS
from sounds_infected import ONE_SHOTS as INFECTED
from sounds_infected import burst, swell, throat
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix, noise, struck, sweep, times, tone,
    unit, wobble,
)

NIGHTJAR = [(900, 160, 1.0), (2100, 260, 0.9), (4700, 900, 0.7)]
DRIFT = [(300, 110, 1.0), (760, 150, 0.8), (1900, 380, 0.3)]
WOMAN = [(760, 190, 1.0), (1400, 260, 0.6), (3000, 600, 0.3)]
KINDS = ("notice", "attack", "hurt", "death")
FIRST = {**BASICS, **INFECTED}
CALLERS = ("crawler", "shrieker", "bloater", "lurker", "spitter", "brute")


def again(name: str, pitch: float) -> Recipe:
    """Another take of a sound: new random movement, and a throat of another size."""

    def recipe(rng: Rng) -> np.ndarray:
        signal = FIRST[name](rng)
        at = np.arange(0, len(signal) - 1, pitch)
        return np.interp(at, np.arange(len(signal)), signal)

    return recipe


def second_takes() -> dict[str, Recipe]:
    result = {}
    for kind in ("husk", "sprinter", *CALLERS):
        for what in KINDS:
            result[f"infected.{kind}_{what}_2"] = again(f"infected.{kind}_{what}", 1.09)
        result[f"infected.{kind}_attack_3"] = again(f"infected.{kind}_attack", 0.92)
        result[f"infected.{kind}_hurt_3"] = again(f"infected.{kind}_hurt", 0.9)
    for kind in CALLERS:
        result[f"infected.{kind}_call_2"] = again(f"infected.{kind}_call", 0.93)
    return result


def trill(rng: Rng, seconds: float, start: float, end: float, speed: float) -> np.ndarray:
    """The Nightjar's churring: one note that beats fast, as the bird's does."""
    beat = np.clip(np.sin(2 * np.pi * speed * times(seconds)) * 2.0 + 0.6, 0, 1)
    low = throat(rng, seconds, [(0, start), (seconds, end)], swell(seconds), NIGHTJAR, 0.3, 0.3)
    return low * beat


def rattle(rng: Rng, seconds: float, loud: list) -> np.ndarray:
    """Wing cases that beat against each other, dry as a snake's tail."""
    beat = np.clip(np.sin(2 * np.pi * np.cumsum(curve(seconds, (0, 38), (seconds, 62))) / RATE) * 3, 0, 1)
    return unit(noise(rng, seconds, 3800, 11000) * beat) * curve(seconds, *loud)


def jar(rng: Rng, seconds: float, pitch: list, loud: list, rough: float, breath: float) -> np.ndarray:
    """The Nightjar cries through its wings. The Shrieker has a throat and nothing else."""
    low = [(at, hertz * 0.42) for at, hertz in pitch]
    cry_part = throat(rng, seconds, low, loud, NIGHTJAR, rough, breath)
    thrum = tone(np.full(round(seconds * RATE), 74.0) * (1 + 0.1 * wobble(rng, seconds, 6)), "saw")
    thrum = unit(filtered(thrum, 50, 260)) * curve(seconds, *loud)
    return mix(seconds, (0, 0.6, cry_part), (0, 0.75, rattle(rng, seconds, loud)), (0, 0.4, thrum))


def wing_step(rng: Rng) -> np.ndarray:
    claw = struck(0.08, 2600 * rng.uniform(0.9, 1.1), [1, 1.6], 0.006)
    return mix(0.16, (0, 0.5, claw), (0.01, 0.4, noise(rng, 0.1, 1800, 8000) * decay(0.1, 0.01)))


def many(rng: Rng, seconds: float, pitch: float, end: float, count: int) -> np.ndarray:
    """Several throats that do not quite agree. The Drift moves as one body."""
    parts = []
    for index in range(count):
        note = pitch * rng.uniform(0.85, 1.2)
        part = throat(rng, seconds, [(0, note), (seconds, note * end)], swell(seconds), DRIFT, 0.7, 0.5)
        parts.append((index * 0.07, 0.8, part))
    return mix(seconds + 0.07 * count, *parts)


def shout(rng: Rng, seconds: float, pitch: float, syllables: int, mouth=HUMAN) -> np.ndarray:
    """Called out in haste: words nobody can make out."""
    parts = []
    length = seconds / syllables
    for index in range(syllables):
        note = pitch * rng.uniform(0.92, 1.12) * (1.12 if index == syllables - 1 else 1.0)
        shape = [(f * rng.uniform(0.8, 1.25), w, g) for f, w, g in mouth]
        loud = [(0, 0), (0.025, 1), (length * 0.75, 0.75), (length, 0)]
        part = voice(rng, length, [(0, note), (length, note * 0.86)], loud, shape, 0.45, 0.25)
        parts.append((index * length * 0.96, 1.0, part))
    return mix(seconds + 0.05, *parts)


def cry(rng: Rng, seconds: float, start: float, end: float, mouth=HUMAN) -> np.ndarray:
    return voice(rng, seconds, [(0, start), (seconds, end)], burst(seconds), mouth, 0.4, 0.35)


def masked(rng: Rng, signal: np.ndarray) -> np.ndarray:
    """Through a gas mask and its speaker, with a click at either end."""
    seconds = len(signal) / RATE + 0.12
    talk = drive(filtered(signal, 420, 2600, 3), 2.5)
    return mix(seconds, (0.05, 0.9, talk), (0, 0.3, click(rng, 2100)), (seconds - 0.1, 0.25, click(rng, 1700)),
               (0.02, 0.05, noise(rng, seconds - 0.05, 800, 3000)))


def chant(rng: Rng, root: float) -> np.ndarray:
    """One long vowel in fifths, that brings the infected."""
    parts = []
    for ratio, gain in ((1, 1.0), (1.5, 0.6), (2.01, 0.35)):
        pitch = [(0, root * ratio * 0.94), (0.5, root * ratio), (2.6, root * ratio), (3.0, root * ratio * 0.9)]
        parts.append((0, gain, voice(rng, 3.0, pitch, swell(3.0), HUMAN, 0.2, 0.15)))
    return mix(3.0, *parts)


def servo(rng: Rng, seconds: float, start: float, end: float) -> np.ndarray:
    whine = sweep(seconds, start, end, "saw") * curve(seconds, (0, 0), (0.04, 1), (seconds - 0.05, 0.8), (seconds, 0))
    return filtered(whine + 0.2 * noise(rng, seconds, 1500, 6000) * np.abs(whine), 200, 4500)


def alarm(rng: Rng, *beeps: tuple[float, float]) -> np.ndarray:
    seconds = beeps[-1][0] + 0.25
    notes = [(at, 0.8, filtered(tone(np.full(round(0.14 * RATE), pitch), "square"), 300, 4000)
              * curve(0.14, (0, 0), (0.01, 1), (0.12, 1), (0.14, 0))) for at, pitch in beeps]
    return mix(seconds, *notes, (0, 0.05, noise(rng, seconds, 500, 3000)))


def drone(rng: Rng) -> np.ndarray:
    """Four rotors a little out of step. Whole turns, so it loops."""
    t = times(4.0)
    result = np.zeros(len(t))
    for base in (186, 191, 197, 203.5):
        for harmonic in range(1, 7):
            result += np.sin(2 * np.pi * base * harmonic * t + base * harmonic) / harmonic**1.3
    chop = 0.75 + 0.25 * np.sin(2 * np.pi * 11 * t)
    return unit(result) * chop + 0.12 * noise(rng, 4.0, 1500, 7000)


def searchlight(rng: Rng) -> np.ndarray:
    t = times(4.0)
    hum = sum(np.sin(2 * np.pi * 100 * k * t) / k for k in (1, 2, 3, 5))
    return 0.6 * hum + 0.12 * noise(rng, 4.0, 2500, 6000) * (0.6 + 0.4 * wobble(rng, 4.0, 6))


ONE_SHOTS: dict[str, Recipe] = {
    **second_takes(),
    "infected.nightjar_call": lambda r: distant(r, trill(r, 2.6, 640, 560, 27), 3.6),
    "infected.nightjar_call_2": lambda r: distant(r, trill(r, 2.2, 720, 590, 31), 3.2),
    "infected.nightjar_notice": lambda r: mix(
        1.5, (0, 0.8, trill(r, 0.6, 620, 1150, 34)),
        (0.4, 1.0, jar(r, 1.0, [(0, 1100), (0.2, 1500), (1.0, 780)], burst(1.0), 0.6, 0.4))),
    "infected.nightjar_attack": lambda r: jar(
        r, 0.45, [(0, 900), (0.45, 1400)], burst(0.45), 0.7, 0.6),
    "infected.nightjar_attack_2": lambda r: jar(
        r, 0.5, [(0, 1250), (0.5, 700)], burst(0.5), 0.8, 0.6),
    "infected.nightjar_hurt": lambda r: jar(
        r, 0.3, [(0, 1500), (0.3, 1000)], burst(0.3), 0.4, 0.4),
    "infected.nightjar_hurt_2": lambda r: jar(
        r, 0.36, [(0, 1300), (0.36, 820)], burst(0.36), 0.5, 0.5),
    "infected.nightjar_death": lambda r: mix(
        2.2, (0, 1, jar(r, 1.6, [(0, 1500), (0.5, 900), (1.6, 140)], burst(1.6), 0.7, 0.6)),
        (1.2, 0.5, trill(r, 0.9, 240, 120, 17))),
    "infected.nightjar_step_1": wing_step,
    "infected.nightjar_step_2": wing_step,
    "infected.nightjar_step_3": wing_step,
    "infected.drift_notice": lambda r: many(r, 1.4, 78, 0.8, 4),
    "infected.drift_notice_2": lambda r: many(r, 1.6, 66, 1.25, 4),
    "infected.drift_attack": lambda r: many(r, 0.6, 105, 0.7, 3),
    "infected.drift_hurt": lambda r: many(r, 0.35, 130, 0.6, 2),
    "infected.drift_death": lambda r: many(r, 1.6, 100, 0.35, 4),
    # People
    "humans.scavenger_notice": lambda r: shout(r, 0.6, 165, 2),
    "humans.scavenger_notice_2": lambda r: shout(r, 0.85, 148, 3),
    "humans.scavenger_attack": lambda r: cry(r, 0.35, 190, 130),
    "humans.scavenger_attack_2": lambda r: cry(r, 0.42, 160, 210),
    "humans.scavenger_hurt": lambda r: cry(r, 0.3, 230, 150),
    "humans.scavenger_hurt_2": lambda r: cry(r, 0.36, 205, 120),
    "humans.scavenger_death": lambda r: cry(r, 1.3, 215, 70),
    "humans.scavenger_death_2": lambda r: cry(r, 1.0, 180, 82),
    "humans.surrender": lambda r: shout(r, 1.1, 205, 4),
    "humans.flee": lambda r: shout(r, 0.8, 235, 3),
    "humans.trooper_notice": lambda r: masked(r, shout(r, 0.7, 128, 3)),
    "humans.trooper_notice_2": lambda r: masked(r, shout(r, 0.95, 118, 4)),
    "humans.trooper_attack": lambda r: masked(r, cry(r, 0.35, 150, 120)),
    "humans.trooper_hurt": lambda r: masked(r, cry(r, 0.3, 190, 125)),
    "humans.trooper_hurt_2": lambda r: masked(r, cry(r, 0.34, 168, 110)),
    "humans.trooper_death": lambda r: masked(r, cry(r, 1.0, 175, 70)),
    "humans.trooper_step_1": lambda r: mix(0.3, (0, 1, step(r, 1.9)), (0.04, 0.12, click(r, 1400, 0.004))),
    "humans.trooper_step_2": lambda r: mix(0.3, (0, 1, step(r, 1.9)), (0.05, 0.12, click(r, 1250, 0.004))),
    "humans.acolyte_notice": lambda r: shout(r, 1.0, 225, 2, WOMAN),
    "humans.acolyte_hurt": lambda r: cry(r, 0.32, 340, 230, WOMAN),
    "humans.acolyte_hurt_2": lambda r: cry(r, 0.38, 300, 190, WOMAN),
    "humans.acolyte_death": lambda r: cry(r, 1.5, 330, 150, WOMAN),
    "humans.chant": partial(chant, root=110),
    "humans.chant_2": partial(chant, root=98),
    # Machines
    "machine.turret_notice": lambda r: mix(
        0.9, (0, 0.8, servo(r, 0.35, 180, 620)), (0.36, 0.8, alarm(r, (0, 880), (0.18, 880)))),
    "machine.searchlight_notice": lambda r: mix(
        1.0, (0, 0.8, click(r, 480, 0.03)), (0.1, 0.7, alarm(r, (0, 520), (0.2, 660), (0.4, 520)))),
    "machine.drone_notice": lambda r: alarm(r, (0, 1320), (0.1, 1760), (0.2, 1320), (0.3, 1760)),
    "machine.turret_shot": lambda r: shot(r, 0.5, 1.5, 0.8, 0.08),
    "machine.broken": lambda r: mix(
        1.4, (0, 1, hit(r, 1.2, 1.0, 0)), (0.02, 0.6, servo(r, 1.1, 700, 60)),
        (0.05, 0.7, crackle(r, 1.2, 40, 0.004) * decay(1.2, 0.3)),
        (0.1, 0.4, struck(0.8, 340, [1, 2.3, 3.9], 0.1))),
    "machine.switch_off": lambda r: mix(1.0, (0, 0.6, clicks(r, 0.2, (0, 900))), (0.02, 0.8, servo(r, 0.9, 420, 50))),
}

LOOPS: dict[str, Recipe] = {"machine.drone": drone, "machine.searchlight": searchlight}
