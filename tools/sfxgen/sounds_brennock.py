"""Downtown: car alarms and roofs that give way."""

import numpy as np
from sounds import Recipe, Rng, click, hit
from synth import crackle, curve, decay, drive, filtered, mix, noise, sweep, times, tone


def car_alarm(_rng: Rng) -> np.ndarray:
    """Two notes, four times, through a cheap horn."""
    t = times(1.4)
    pitch = np.where((t * 1000 // 175) % 2 == 0, 610.0, 470.0)
    return filtered(drive(tone(pitch, "saw"), 3), 350, 3400) * curve(1.4, (0, 0), (0.01, 1), (1.36, 1), (1.4, 0))


def roof_groan(rng: Rng) -> np.ndarray:
    low = drive(sweep(1.3, 74, 52, "saw"), 2) * curve(1.3, (0, 0), (0.25, 1), (0.6, 0.35), (0.85, 0.9), (1.3, 0))
    return mix(1.5, (0, 0.8, filtered(low, 40, 700)), (0.2, 0.7, crackle(rng, 1.1, 26, 0.008) * decay(1.1, 0.5)))


def roof_falls(rng: Rng) -> np.ndarray:
    rubble = crackle(rng, 2.2, 90, 0.006) * decay(2.2, 0.6)
    return mix(2.6, (0, 0.8, crackle(rng, 0.4, 60, 0.004)), (0.15, 1.0, hit(rng, 1.4, 1.0, 0)),
               (0.15, 0.9, sweep(0.8, 80, 26) * decay(0.8, 0.2)), (0.25, 0.7, rubble),
               (0.2, 0.4, filtered(noise(rng, 2.2, 200, 2400), 200, 2400) * decay(2.2, 0.5)))


def growl(seconds: float, start: float, end: float, rough: float) -> np.ndarray:
    """A throat much larger than a man's."""
    t = times(seconds)
    voice = drive(sweep(seconds, start, end, "saw"), 3) * (0.65 + 0.35 * np.sin(2 * np.pi * rough * t))
    return filtered(voice, 70, 1900)


def howl(rng: Rng) -> np.ndarray:
    rise = drive(sweep(0.9, 240, 620), 2) * curve(0.9, (0, 0), (0.2, 1), (0.9, 1))
    fall = drive(sweep(1.6, 620, 310), 2) * curve(1.6, (0, 1), (0.8, 0.8), (1.6, 0))
    breath = noise(rng, 2.6, 500, 3200) * curve(2.6, (0, 0), (0.5, 0.35), (2.6, 0))
    return mix(2.8, (0, 0.7, rise), (0.9, 0.7, fall), (0.03, 0.5, growl(2.4, 118, 84, 27)), (0, 0.4, breath))


ONE_SHOTS: dict[str, Recipe] = {
    "brennock.car_alarm": car_alarm,
    "brennock.roof_groan": roof_groan,
    "brennock.roof_falls": roof_falls,
    "brennock.uv_on": lambda r: mix(1.0, (0, 0.8, click(r, 700, 0.02)), (0.08, 0.5, crackle(r, 0.3, 40, 0.004)),
                                    (0.1, 0.5, filtered(drive(tone(np.full(len(times(0.9)), 120.0), "saw"), 2), 100, 2400)
                                     * curve(0.9, (0, 0), (0.2, 1), (0.9, 0)))),
    "infected.roost_alpha_call": lambda r: growl(1.5, 74, 58, 19) * curve(1.5, (0, 0), (0.3, 1), (1.5, 0)),
    "infected.roost_alpha_special": lambda r: growl(0.85, 90, 210, 33) * curve(0.85, (0, 0), (0.6, 1), (0.85, 0)),
    "infected.roost_alpha_land": lambda r: mix(1.2, (0, 1.0, hit(r, 1.0, 1.0, 0)), (0, 0.9, sweep(0.5, 88, 30) * decay(0.5, 0.12)),
                                               (0.05, 0.4, crackle(r, 0.8, 60, 0.004) * decay(0.8, 0.2))),
    "infected.roost_alpha_daze": lambda r: mix(1.8, (0, 0.9, growl(1.5, 420, 130, 41) * decay(1.5, 0.6)),
                                               (0, 0.5, filtered(noise(r, 1.7, 1500, 8000), 1500, 8000) * decay(1.7, 0.7))),
    "infected.roost_alpha_howl": howl,
}
