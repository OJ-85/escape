"""What makes every enemy known by ear: idle calls for those that had none, more takes for the
rest, and voices of their own for the brood and for heavy bodies."""

from functools import partial

import numpy as np
import sounds_coldwater
import sounds_dens
import sounds_foreman
from sounds import HUMAN, HUSK, SPRINTER, Recipe, Rng, bare_step, shuffle, voice
from sounds_infected import ONE_SHOTS as INFECTED
from sounds_infected import bubbles, burst, heavy_step, swell, throat, wet_step
from sounds_people import DRIFT, WOMAN, cry, masked, shout
from sounds_people import ONE_SHOTS as PEOPLE
from synth import curve, decay, mix, noise, resonant, space, struck, times, tone, unit, wobble

BROOD = [(400, 130, 1.0), (1500, 300, 0.9), (3300, 700, 0.4)]
KNOWN = {**INFECTED, **PEOPLE, **sounds_coldwater.ONE_SHOTS, **sounds_dens.ONE_SHOTS, **sounds_foreman.ONE_SHOTS}

NIGHTJAR = ("notice", "attack", "hurt", "death", "step_1", "step_2")


def again(name: str, pitch: float) -> Recipe:
    """Another take of a sound: new random movement, and a throat of another size."""

    def recipe(rng: Rng) -> np.ndarray:
        signal = KNOWN[name](rng)
        return np.interp(np.arange(0, len(signal) - 1, pitch), np.arange(len(signal)), signal)

    return recipe


def takes(kind: str, **pitches: tuple[int, float]) -> dict[str, Recipe]:
    """`notice=(2, 1.1)` makes `<kind>_notice_2` from `<kind>_notice`."""
    return {f"{kind}_{what}_{number}": again(f"{kind}_{what}", pitch) for what, (number, pitch) in pitches.items()}


def moan(rng: Rng, seconds: float, pitch: float, bend: float) -> np.ndarray:
    """The Husk: a tired breath that turns into a voice and gives up."""
    path = [(0, pitch * 0.9), (seconds * 0.4, pitch * bend), (seconds, pitch * 0.75)]
    air = noise(rng, seconds, 300, 2600) * curve(seconds, (0, 0), (seconds * 0.25, 0.7), (seconds, 0))
    return mix(seconds, (0, 1, voice(rng, seconds, path, swell(seconds), HUSK, 0.55, 0.9)), (0, 0.16, air))


def pant(rng: Rng, breaths: int, pause: float) -> np.ndarray:
    """The Sprinter: quick breath through teeth, in and out, never resting."""
    parts = []
    for index in range(breaths * 2):
        length = pause * rng.uniform(0.75, 0.95)
        out = index % 2 == 1
        air = resonant(rng.standard_normal(round(length * 44100)), SPRINTER if out else [(2600, 900, 1.0), (4200, 900, 0.5)])
        shape = curve(length, (0, 0), (length * 0.3, 1), (length, 0))
        parts.append((index * pause, 1.0 if out else 0.5, unit(air) * shape))
        if out:
            parts.append((index * pause, 0.5, voice(rng, length, [(0, 310), (length, 240)], burst(length), SPRINTER, 0.8, 0.4)))
    return mix(breaths * 2 * pause + 0.1, *parts)


def murmur(rng: Rng, seconds: float, pitch: float) -> np.ndarray:
    """The Drift: many mouths, one slow wave."""
    parts = []
    for index in range(6):
        note = pitch * rng.uniform(0.8, 1.35)
        path = [(0, note * 0.9), (seconds * 0.5, note * 1.1), (seconds, note * 0.85)]
        parts.append((index * 0.11, 0.7, throat(rng, seconds, path, swell(seconds), DRIFT, 0.35, 0.7)))
    return mix(seconds + 0.7, *parts)


def chirp(rng: Rng, seconds: float, start: float, end: float, loud: list) -> np.ndarray:
    """The brood: a baby's throat in a body that is too small for it, and full of water."""
    path = [(0, start * 0.55), (seconds * 0.3, start * 0.66), (seconds, end * 0.55)]
    wet = bubbles(rng, max(seconds, 0.2), 6, 240, 700)[: round(seconds * 44100)]
    return mix(seconds, (0, 1, throat(rng, seconds, path, loud, BROOD, 0.6, 0.35)), (0, 0.8, wet * curve(seconds, *loud)))


def patter(rng: Rng) -> np.ndarray:
    parts = [(at, rng.uniform(0.6, 1), struck(0.05, rng.uniform(1300, 2000), [1, 1.6], 0.006)) for at in (0, 0.045, 0.1)]
    return mix(0.2, *parts, (0.01, 0.4, noise(rng, 0.15, 400, 3000) * decay(0.15, 0.02)))


def mother_step(rng: Rng) -> np.ndarray:
    return mix(0.8, (0, 1, heavy_step(rng)), (0.03, 0.6, wet_step(rng)), (0.12, 0.25, bubbles(rng, 0.5, 5, 120, 400)))


def crowd_step(rng: Rng) -> np.ndarray:
    """The Deep Choir walks on the feet of everybody it is made of."""
    return mix(0.9, (0, 1, heavy_step(rng)), *[(rng.uniform(0.02, 0.32), rng.uniform(0.3, 0.6), wet_step(rng)) for _ in range(4)])


def sung(rng: Rng, seconds: float, notes: list[tuple[float, float]], loud: list[tuple[float, float]]) -> np.ndarray:
    """One thin voice that has left the Choir and still sings its part: a boy's, almost a
    whistle, with nothing of a throat in it."""
    path = curve(seconds, *notes) * (1 + 0.012 * np.sin(2 * np.pi * 5.6 * times(seconds)) + 0.004 * wobble(rng, seconds, 9))
    pure = tone(path) + 0.22 * tone(2 * path) + 0.05 * tone(3 * path)
    return space(rng, (pure + 0.05 * noise(rng, seconds, 2600, 7000)) * curve(seconds, *loud), 0.12, 0.35)


def plated_step(rng: Rng) -> np.ndarray:
    plate = struck(0.6, rng.uniform(210, 260), [1, 1.83, 2.71, 3.9], 0.07)
    return mix(0.8, (0, 1, heavy_step(rng)), (0.02, 0.35, plate), (0.16, 0.18, struck(0.4, 540, [1, 2.3], 0.04)))


def mutter(rng: Rng, seconds: float, pitch: float, words: int, mouth=HUMAN) -> np.ndarray:
    """Somebody who talks to himself on a long watch."""
    parts, at = [], 0.0
    for _ in range(words):
        length = seconds / words * rng.uniform(0.6, 0.95)
        parts.append((at, rng.uniform(0.6, 1.0), shout(rng, length, pitch * rng.uniform(0.9, 1.1), int(rng.integers(1, 4)), mouth)))
        at += seconds / words
    return mix(seconds + 0.2, *parts) * 0.8


def humming(rng: Rng, notes: tuple[float, ...]) -> np.ndarray:
    parts = []
    for index, note in enumerate(notes):
        hertz = np.full(round(0.75 * 44100), note) * (1 + 0.012 * wobble(rng, 0.75, 5))
        tune = resonant(tone(hertz, "saw"), [(320, 90, 1.0), (900, 200, 0.2)])
        parts.append((index * 0.62, 0.9, unit(tune) * curve(0.75, (0, 0), (0.12, 1), (0.55, 0.8), (0.75, 0))))
    return mix(len(notes) * 0.62 + 0.3, *parts)


CALLERS = ("crawler", "shrieker", "bloater", "lurker", "spitter", "brute")

ONE_SHOTS: dict[str, Recipe] = {
    "infected.husk_call": partial(moan, seconds=1.9, pitch=74, bend=1.25),
    "infected.husk_call_2": partial(moan, seconds=2.4, pitch=66, bend=1.1),
    "infected.husk_call_3": partial(moan, seconds=1.5, pitch=82, bend=1.4),
    "infected.husk_call_4": partial(moan, seconds=2.1, pitch=92, bend=0.85),
    "infected.sprinter_call": partial(pant, breaths=3, pause=0.2),
    "infected.sprinter_call_2": partial(pant, breaths=4, pause=0.17),
    "infected.sprinter_call_3": partial(pant, breaths=2, pause=0.24),
    "infected.drift_call": partial(murmur, seconds=3.0, pitch=70),
    "infected.drift_call_2": partial(murmur, seconds=3.6, pitch=62),
    "infected.drift_attack_2": again("infected.drift_attack", 1.12),
    "infected.drift_hurt_2": again("infected.drift_hurt", 0.9),
    "infected.husk_step_4": shuffle,
    "infected.sprinter_step_4": bare_step,
    # More takes, so that a crowd of one kind does not sound like one animal
    **{key: value for kind in CALLERS for key, value in takes(f"infected.{kind}", call=(3, 1.08), notice=(3, 0.93)).items()},
    **takes("infected.caller", call=(2, 1.07), notice=(2, 0.94), attack=(2, 1.09), hurt=(2, 0.92)),
    **takes("infected.cantor", call=(2, 0.94), notice=(2, 1.06), attack=(2, 0.92), hurt=(2, 1.09)),
    **takes("infected.nightjar", notice=(2, 1.1), death=(2, 0.92)),
    **takes("infected.den_mother", attack=(2, 0.92), hurt=(2, 1.08)),
    **takes("infected.foreman", attack=(2, 0.92), hurt=(2, 1.08)),
    "infected.den_mother_step_1": mother_step,
    "infected.den_mother_step_2": mother_step,
    "infected.foreman_step_1": plated_step,
    "infected.foreman_step_2": plated_step,
    # The brood of the Den Mother
    "infected.den_brood_call": lambda r: mix(0.9, *[(i * 0.28, 1 - i * 0.2, chirp(r, 0.22, 620, 540, swell(0.22))) for i in range(3)]),
    "infected.den_brood_call_2": lambda r: mix(0.7, *[(i * 0.3, 1, chirp(r, 0.26, 700, 460, swell(0.26))) for i in range(2)]),
    "infected.den_brood_notice": lambda r: chirp(r, 0.6, 640, 980, burst(0.6)),
    "infected.den_brood_notice_2": lambda r: chirp(r, 0.7, 560, 1050, burst(0.7)),
    "infected.den_brood_attack": lambda r: chirp(r, 0.28, 980, 600, burst(0.28)),
    "infected.den_brood_attack_2": lambda r: chirp(r, 0.32, 860, 640, burst(0.32)),
    "infected.den_brood_hurt": lambda r: chirp(r, 0.2, 1250, 900, burst(0.2)),
    "infected.den_brood_hurt_2": lambda r: chirp(r, 0.24, 1120, 760, burst(0.24)),
    "infected.den_brood_death": lambda r: mix(0.9, (0, 1, chirp(r, 0.6, 1150, 260, burst(0.6))), (0.3, 0.5, bubbles(r, 0.5, 8, 300, 900))),
    "infected.den_brood_step_1": patter,
    "infected.den_brood_step_2": patter,
    # The Deep Choir, and the voices that come loose from it
    "infected.deep_choir_step_1": crowd_step,
    "infected.deep_choir_step_2": crowd_step,
    "infected.deep_choir_voice_call": lambda r: sung(r, 1.4, [(0, 392), (0.6, 392), (0.7, 466), (1.4, 440)], swell(1.4)),
    "infected.deep_choir_voice_call_2": lambda r: sung(r, 1.2, [(0, 440), (0.5, 440), (0.6, 349), (1.2, 349)], swell(1.2)),
    "infected.deep_choir_voice_notice": lambda r: sung(r, 0.9, [(0, 392), (0.2, 587), (0.9, 622)], burst(0.9)),
    "infected.deep_choir_voice_attack": lambda r: sung(r, 0.35, [(0, 622), (0.35, 392)], burst(0.35)),
    "infected.deep_choir_voice_hurt": lambda r: sung(r, 0.25, [(0, 740), (0.25, 554)], burst(0.25)),
    "infected.deep_choir_voice_death": lambda r: sung(r, 1.3, [(0, 622), (0.4, 466), (1.3, 196)], burst(1.3)),
    # The Roost: the same clicks as the Nightjar, from a much larger throat and from very small ones
    **{f"infected.roost_alpha_{key}": again(f"infected.nightjar_{key}", 0.62) for key in NIGHTJAR},
    **{f"infected.roost_young_{key}": again(f"infected.nightjar_{key}", 1.6) for key in NIGHTJAR},
    # People who do not know yet that somebody is there
    "humans.scavenger_call": lambda r: mutter(r, 1.6, 128, 3),
    "humans.scavenger_call_2": lambda r: mix(1.4, (0, 0.8, noise(r, 0.3, 500, 4000) * decay(0.3, 0.05, 0.02)), (0.4, 0.9, mutter(r, 0.9, 118, 2))),
    "humans.scavenger_call_3": lambda r: humming(r, (131, 147, 175, 147)),
    "humans.trooper_call": lambda r: masked(r, mutter(r, 1.7, 112, 4)),
    "humans.trooper_call_2": lambda r: masked(r, mutter(r, 1.2, 105, 2)),
    "humans.trooper_attack_2": lambda r: masked(r, cry(r, 0.4, 135, 165)),
    "humans.trooper_death_2": lambda r: masked(r, cry(r, 0.8, 160, 82)),
    "humans.acolyte_call": lambda r: humming(r, (294, 349, 392, 349, 294)),
    "humans.acolyte_call_2": lambda r: humming(r, (220, 262, 294, 262)),
    "humans.acolyte_notice_2": lambda r: shout(r, 0.8, 250, 3, WOMAN),
    "humans.acolyte_attack": lambda r: cry(r, 0.4, 270, 340, WOMAN),
    "humans.acolyte_attack_2": lambda r: cry(r, 0.45, 310, 250, WOMAN),
    "humans.acolyte_death_2": lambda r: cry(r, 1.1, 300, 170, WOMAN),
}
