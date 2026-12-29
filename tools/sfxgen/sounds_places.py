"""Doors and the night outside, the story, the radio and the state of the player's body."""

from functools import partial

import numpy as np
from sounds import (
    METAL, SPRINTER, Recipe, Rng, blips, click, clicks, creak, distant, heartbeat, knock,
    radio_speech, rustle, shatter, shot, static, thump, voice, whoosh,
)
from sounds_infected import bubbles, burst, splash, swell, throat
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix, mix_loop, noise, resonant, space, struck,
    sweep, times, tone, unit, wobble,
)

CROW = [(1250, 260, 1.0), (2300, 400, 0.8), (3600, 700, 0.4)]
DOG = [(520, 160, 1.0), (1150, 260, 0.8), (2500, 600, 0.3)]
WHISPER = [(1500, 500, 1.0), (2900, 700, 0.8), (5200, 1200, 0.5)]


def bell(seconds: float, pitch: float, half: float) -> np.ndarray:
    return struck(seconds, pitch, [0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.01], half, 0.35)


def knocks(rng: Rng, count: int, pitch: float, pause: float) -> np.ndarray:
    blows = [(i * pause * rng.uniform(0.94, 1.06), rng.uniform(0.75, 1), knock(rng, pitch, 0.03)) for i in range(count)]
    return mix(count * pause + 0.4, *blows)


def barks(rng: Rng, count: int, pitch: float) -> np.ndarray:
    parts, at = [], 0.0
    for _ in range(count):
        bark = voice(rng, 0.17, [(0, pitch), (0.05, pitch * 1.5), (0.17, pitch * 0.8)], burst(0.17), DOG, 0.6, 0.5)
        parts.append((at, rng.uniform(0.7, 1), bark))
        at += rng.uniform(0.28, 0.5)
    return distant(rng, mix(at + 0.3, *parts), at + 1.6)


def caws(rng: Rng, count: int) -> np.ndarray:
    parts = [(i * rng.uniform(0.42, 0.5), 1, voice(rng, 0.32, [(0, 460), (0.32, 390)], burst(0.32), CROW, 0.8, 0.6))
             for i in range(count)]
    return filtered(space(rng, mix(count * 0.5 + 1.0, *parts), 0.4, 0.5), 400, 4000)


def firefight(rng: Rng, bursts: int) -> np.ndarray:
    parts, at = [], 0.1
    for _ in range(bursts):
        for index in range(int(rng.integers(2, 6))):
            parts.append((at + index * 0.11, rng.uniform(0.6, 1), shot(rng, 0.35, 1, 0.8, 0.06)))
        at += rng.uniform(0.7, 1.4)
    return filtered(space(rng, mix(at + 1.5, *parts), 0.6, 0.7), 90, 1100)


def helicopter(rng: Rng) -> np.ndarray:
    seconds = 9.0
    blades = np.abs(np.sin(np.pi * 11.5 * times(seconds))) ** 6
    body = noise(rng, seconds, 40, 420) * (0.25 + blades) + 0.1 * tone(np.full(len(blades), 148.0), "saw")
    return filtered(body, 40, 900) * curve(seconds, (0, 0), (3.6, 1), (5.2, 1), (9.0, 0)) ** 1.5


def train_horn(rng: Rng) -> np.ndarray:
    chord = sum(tone(np.full(round(2.4 * RATE), pitch), "saw") for pitch in (277.0, 329.6, 415.3, 466.2))
    blast = filtered(unit(chord), 150, 1800) * curve(2.4, (0, 0), (0.15, 1), (2.0, 0.9), (2.4, 0))
    return distant(rng, blast, 5.0)


def owl(rng: Rng) -> np.ndarray:
    hoots = [(0, 0.22), (0.36, 0.14), (0.56, 0.14), (0.8, 0.5)]
    parts = [(at, 1, tone(curve(length, (0, 330), (length * 0.4, 372), (length, 322)) * (1 + 0.004 * wobble(rng, length, 12)))
              * curve(length, (0, 0), (length * 0.3, 1), (length, 0))) for at, length in hoots]
    return distant(rng, mix(1.5, *parts), 3.0)


def whisper(rng: Rng, seconds: float) -> np.ndarray:
    """Breath shaped like speech. There is nobody there."""
    gate = np.clip(wobble(rng, seconds, 7) + 0.25, 0, 1)
    air = resonant(rng.standard_normal(round(seconds * RATE)), [(f * rng.uniform(0.8, 1.2), w, g) for f, w, g in WHISPER])
    return space(rng, unit(air) * gate * curve(seconds, *swell(seconds)), 0.2, 0.4)


def cough(rng: Rng, count: int) -> np.ndarray:
    parts = []
    for index in range(count):
        bark = noise(rng, 0.2, 300, 3800) * decay(0.2, 0.035, 0.004)
        chest = voice(rng, 0.2, [(0, 150), (0.2, 95)], burst(0.2), [(560, 200, 1), (1300, 300, 0.5)], 0.7, 0.8)
        parts.append((index * 0.3, 1 - index * 0.15, mix(0.25, (0, 0.8, bark), (0, 0.7, chest))))
    return mix(count * 0.3 + 0.1, *parts)


def sting(rng: Rng, seconds: float, *notes: tuple[float, float, float]) -> np.ndarray:
    """A few low notes for the story, given as start, pitch and loudness."""
    parts = [(at, gain, filtered(struck(seconds - at, pitch, [1, 2.0, 3.01, 4.02], 0.5, 1.0), 0, 2600)) for at, pitch, gain in notes]
    return space(rng, mix(seconds, *parts), 0.7, 0.4)


def swell_up(rng: Rng, seconds: float, start: float, end: float) -> np.ndarray:
    body = sweep(seconds, start, end, "saw") + sweep(seconds, start * 1.007, end * 1.06, "saw")
    return filtered(body, 40, 900) * curve(seconds, (0, 0), (seconds * 0.8, 1), (seconds, 0))


def hum_stop(rng: Rng) -> np.ndarray:
    pitch = curve(1.4, (0, 120), (0.3, 118), (1.4, 30))
    return mix(1.6, (0, 1, click(rng, 420, 0.03)), (0, 0.8, filtered(tone(pitch, "saw"), 60, 900) * curve(1.4, (0, 1), (1.4, 0))))


def hum_start(rng: Rng) -> np.ndarray:
    pitch = curve(1.4, (0, 40), (0.9, 120), (1.4, 120))
    return mix(1.6, (0, 1, click(rng, 520, 0.03)), (0.05, 0.7, filtered(tone(pitch, "saw"), 60, 900) * curve(1.4, (0, 0), (0.7, 1), (1.4, 0))))


def tune(rng: Rng) -> np.ndarray:
    seconds = 1.6
    whistle = tone(700 + 900 * np.abs(wobble(rng, seconds, 3)))
    return filtered(0.4 * whistle + noise(rng, seconds, 500, 3500), 400, 3200) * curve(seconds, (0, 0), (0.05, 1), (1.4, 0.7), (1.6, 0))


def heartbeat_fast(rng: Rng) -> np.ndarray:
    return mix_loop(1.2, (0, 1, heartbeat(rng)[: round(0.6 * RATE)]), (0.6, 0.95, heartbeat(rng)[: round(0.6 * RATE)]))


def dawn(rng: Rng) -> np.ndarray:
    """A few birds that are left."""
    air = 0.25 * noise(rng, 16.0, 80, 400) * (0.7 + 0.3 * wobble(rng, 16.0, 0.4))
    songs = []
    for start in rng.uniform(0, 16, 15):
        base, count = rng.uniform(2300, 4300), int(rng.integers(2, 6))
        for index in range(count):
            note = sweep(0.09, base * rng.uniform(0.9, 1.2), base * rng.uniform(0.9, 1.3)) * curve(0.09, (0, 0), (0.03, 1), (0.09, 0))
            songs.append((start + index * 0.13, rng.uniform(0.05, 0.22), note))
    return air + space(rng, mix_loop(16.0, *songs), 0.3, 0.4)


def insects(rng: Rng) -> np.ndarray:
    buzz = noise(rng, 12.0, 3800, 7500) * (0.5 + 0.5 * np.sin(2 * np.pi * 17 * times(12.0))) * (0.6 + 0.4 * wobble(rng, 12.0, 0.6))
    return 0.35 * buzz + 0.3 * noise(rng, 12.0, 80, 500)


def den(rng: Rng) -> np.ndarray:
    """It breathes, once in six seconds."""
    t = times(12.0)
    breath = (0.5 - 0.5 * np.cos(2 * np.pi * t / 6.0)) ** 2
    low = noise(rng, 12.0, 45, 240) * (0.4 + breath)
    air = noise(rng, 12.0, 500, 2200) * breath * 0.16
    drips = [(s, rng.uniform(0.1, 0.35), bubbles(rng, 0.4, 2, 180, 700)) for s in rng.uniform(0, 12, 9)]
    return low + air + space(rng, mix_loop(12.0, *drips), 0.5, 0.6)


MORE_PLACES: dict[str, Recipe] = {
    "world.knock_1": partial(knocks, count=3, pitch=190, pause=0.24),
    "world.knock_2": partial(knocks, count=4, pitch=175, pause=0.2),
    "world.knock_3": partial(knocks, count=2, pitch=200, pause=0.34),
    "world.pound_1": partial(knocks, count=3, pitch=82, pause=0.7),
    "world.pound_2": partial(knocks, count=2, pitch=74, pause=0.95),
    "world.door_2": lambda r: mix(0.75, (0, 0.6, click(r, 640)), (0.06, 0.6, creak(r, 0.55, 20, 48)), (0.55, 1, knock(r, 88, 0.03))),
    "world.door_3": lambda r: mix(0.7, (0, 0.6, click(r, 780)), (0.05, 0.35, creak(r, 0.4, 35, 70)), (0.42, 1, knock(r, 102, 0.03))),
    "world.door_break_2": lambda r: mix(0.9, (0, 1.2, thump(0.6, 120, 36, 0.08)), (0, 0.8, knock(r, 105, 0.06)), (0.02, 0.6, crackle(r, 0.6, 80, 0.004) * decay(0.6, 0.1))),
    "world.glass_2": lambda r: shatter(r, 1.2, 32),
    "world.stairs": lambda r: mix(1.0, *[(i * 0.2, 0.9 - i * 0.12, knock(r, 150 - i * 9, 0.02)) for i in range(4)]),
    # Far away. They tell that the state is large and that others are out there
    "world.distant_crows_1": partial(caws, count=3),
    "world.distant_crows_2": partial(caws, count=5),
    "world.distant_dog_1": partial(barks, count=3, pitch=230),
    "world.distant_dog_2": partial(barks, count=5, pitch=190),
    "world.distant_shots_1": partial(firefight, bursts=2),
    "world.distant_shots_2": partial(firefight, bursts=4),
    "world.distant_helicopter": helicopter,
    "world.distant_bell": lambda r: distant(r, mix(6.0, (0, 1, bell(5.5, 233, 1.2)), (2.2, 0.9, bell(3.5, 233, 1.2))), 6.5),
    "world.distant_train": train_horn,
    "world.distant_owl": owl,
    "world.distant_metal_1": lambda r: distant(r, mix(1.4, (0, 1, struck(1.2, 180, METAL, 0.18)), (0.3, 0.6, struck(1.0, 210, METAL, 0.14))), 3.0),
    "world.distant_metal_2": lambda r: distant(r, creak(r, 1.8, 24, 55), 3.2),
    "world.distant_scream_2": lambda r: distant(r, voice(r, 1.3, [(0, 520), (0.2, 850), (1.3, 420)], burst(1.3), SPRINTER, 0.5, 0.3), 3.6),
    # The night and the hideout
    "night.dusk": lambda r: sting(r, 5.0, (0, 73.4, 1.0), (0.05, 110.0, 0.6), (1.4, 116.5, 0.6)),
    "night.dawn": lambda r: sting(r, 5.0, (0, 146.8, 0.8), (0.5, 220.0, 0.7), (1.0, 293.7, 0.6), (1.5, 349.2, 0.5)),
    "night.siege_start": lambda r: mix(4.0, (0, 1, swell_up(r, 1.6, 55, 98)), (1.4, 1.2, thump(1.2, 90, 30, 0.25)), (1.4, 0.5, bell(2.5, 98, 0.5))),
    "night.siege_end": lambda r: sting(r, 4.5, (0, 110.0, 1.0), (0.6, 146.8, 0.8), (1.2, 220.0, 0.6)),
    "night.wave": lambda r: distant(r, throat(r, 2.6, [(0, 95), (0.8, 170), (2.6, 80)], swell(2.6), [(500, 160, 1), (1200, 260, 0.5)], 0.8, 0.5), 4.4),
    "night.power_cut": hum_stop,
    "night.power_on": hum_start,
    # The body
    "viral.whisper_1": partial(whisper, seconds=1.8),
    "viral.whisper_2": partial(whisper, seconds=2.4),
    "viral.whisper_3": partial(whisper, seconds=1.4),
    "viral.worse": lambda r: mix(3.0, (0, 0.9, swell_up(r, 1.8, 65, 52)), (0.3, 0.6, heartbeat(r)), (1.3, 0.6, heartbeat(r)), (0.4, 0.25, whisper(r, 2.0))),
    "viral.better": lambda r: mix(2.0, (0, 0.5, noise(r, 1.4, 400, 2600) * curve(1.4, (0, 0), (0.5, 1), (1.4, 0))), (0.6, 0.7, blips(1.3, 0.25, (0, 220), (0.15, 330)))),
    "viral.cough_1": partial(cough, count=2),
    "viral.cough_2": partial(cough, count=3),
    "viral.bleeding": lambda r: mix(0.8, (0, 0.8, splash(r, 0.35)), (0.1, 0.8, heartbeat(r))),
    # The story and the player's progress
    "progress.level": lambda r: blips(1.2, 0.2, (0, 293.7), (0.1, 440), (0.2, 587.3)),
    "progress.quest_new": lambda r: mix(1.6, (0, 0.6, rustle(r, 0.35, 900, 6500, 14)), (0.2, 0.8, blips(1.3, 0.2, (0, 220), (0.14, 330)))),
    "progress.quest_done": lambda r: sting(r, 3.2, (0, 220.0, 0.9), (0.18, 293.7, 0.8), (0.36, 440.0, 0.7)),
    "progress.quest_failed": lambda r: sting(r, 3.0, (0, 146.8, 1.0), (0.3, 138.6, 0.9), (0.6, 110.0, 0.9)),
    "progress.objective": lambda r: mix(0.5, (0, 0.7, blips(0.45, 0.06, (0, 660))), (0, 0.4, rustle(r, 0.2, 1200, 7000, 20))),
    "progress.reputation": lambda r: blips(0.7, 0.1, (0, 330), (0.12, 392)),
    "progress.route": lambda r: mix(2.4, (0, 0.6, rustle(r, 0.4, 800, 6000, 12)), (0.3, 0.7, click(r, 1700)), (0.4, 0.9, sting(r, 2.0, (0, 146.8, 1), (0.15, 220.0, 0.8)))),
    "progress.respawned": lambda r: mix(2.6, (0, 0.8, voice(r, 0.8, [(0, 120), (0.8, 170)], [(0, 0), (0.5, 1), (0.8, 0)], [(700, 300, 1), (1800, 500, 0.6)], 0.2, 2.0)), (0.7, 0.8, heartbeat(r)), (1.6, 0.6, heartbeat(r))),
    "progress.ending": lambda r: sting(r, 8.0, (0, 73.4, 1.0), (0.5, 110.0, 0.8), (1.0, 146.8, 0.8), (2.0, 174.6, 0.7), (3.0, 220.0, 0.7), (4.0, 293.7, 0.6)),
    "progress.noticed": lambda r: mix(1.0, (0, 1, swell_up(r, 0.35, 180, 340)), (0.3, 0.9, thump(0.6, 110, 40, 0.09))),
    "progress.crossing": lambda r: sting(r, 4.0, (0, 98.0, 1.0), (0.4, 146.8, 0.8), (0.8, 196.0, 0.8), (1.2, 293.7, 0.6)),
    # Interface and radio
    "ui.page": lambda r: rustle(r, 0.32, 1200, 8000, 9),
    "ui.map": lambda r: mix(0.6, (0, 1, rustle(r, 0.5, 700, 6500, 11)), (0.4, 0.3, knock(r, 300, 0.01))),
    "ui.board": lambda r: mix(0.7, (0, 0.8, rustle(r, 0.4, 800, 6000, 12)), (0.35, 0.8, click(r, 1500, 0.01)), (0.48, 0.6, click(r, 1650, 0.01))),
    "radio.speech_2": radio_speech,
    "radio.speech_3": radio_speech,
    "radio.speech_4": radio_speech,
    "radio.tune": tune,
    "radio.off": lambda r: mix(0.4, (0, 0.7, static(r)[: round(0.2 * RATE)] * curve(0.2, (0, 1), (0.2, 0))), (0.18, 0.9, click(r, 1300))),
}

MORE_PLACES_LOOPS: dict[str, Recipe] = {
    "ambience.dawn": dawn,
    "ambience.day": insects,
    "ambience.den": den,
    "player.heartbeat_loop": heartbeat_fast,
}
