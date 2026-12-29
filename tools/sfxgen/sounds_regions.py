"""How each region sounds when nothing happens: a bed for each, and calls from far away."""

from functools import partial

import numpy as np
from sounds import METAL, Recipe, Rng, creak, distant, explosion, knock, radio_speech, shatter, shot, siren
from sounds_infected import burst, swell
from sounds_people import WOMAN, chant, shout
from sounds_places import ONE_SHOTS as PLACES
from sounds_places import bell, helicopter
from sounds import voice
from synth import (
    RATE, crackle, curve, decay, drive, filtered, mix, mix_loop, noise, resonant, space, struck, sweep, times, tone,
    unit, wobble,
)

GULL = [(1500, 300, 1.0), (2900, 500, 0.8), (4300, 800, 0.4)]


def again(name: str, pitch: float) -> Recipe:
    def recipe(rng: Rng) -> np.ndarray:
        signal = PLACES[name](rng)
        return np.interp(np.arange(0, len(signal) - 1, pitch), np.arange(len(signal)), signal)

    return recipe


# --- Beds. Everything in them fits into the length a whole number of times


def breath(seconds: float, turns: int, late: float = 0.0) -> np.ndarray:
    return 0.5 - 0.5 * np.cos(2 * np.pi * turns * times(seconds) / seconds + late)


def city(rng: Rng) -> np.ndarray:
    """Brennock: wind between tall houses, a loose sheet, a wire that hums."""
    canyon = noise(rng, 16.0, 90, 380) * (0.4 + breath(16.0, 2)) + 0.3 * noise(rng, 16.0, 700, 1500) * breath(16.0, 3, 1.0) ** 2
    wire = 0.05 * sum(np.sin(2 * np.pi * hertz * times(16.0)) for hertz in (120, 240, 361))
    flaps = [(at, 0.16, filtered(noise(rng, 0.12, 200, 2500) * decay(0.12, 0.02), 0, 1800)) for at in rng.uniform(0, 16, 12)]
    return canyon + wire + mix_loop(16.0, *flaps)


def harbour(rng: Rng) -> np.ndarray:
    """The Stacks: water against a quay, and a plant that hums at 50 hertz."""
    waves = noise(rng, 16.0, 250, 1800) * breath(16.0, 4) ** 3 * 0.5 + noise(rng, 16.0, 200, 900) * breath(16.0, 3, 2.0) ** 3 * 0.4
    hum = 0.16 * sum(np.sin(2 * np.pi * 50 * k * times(16.0)) / k for k in (1, 2, 3, 4))
    clanks = [(at, 0.1, filtered(struck(1.2, rng.uniform(240, 420), METAL, 0.2), 0, 1500)) for at in rng.uniform(0, 16, 5)]
    return waves + hum + 0.3 * noise(rng, 16.0, 40, 160) + space(rng, mix_loop(16.0, *clanks), 0.6, 0.6)


def valley(rng: Rng) -> np.ndarray:
    """Coldwater: wind in dry corn, and a gate."""
    corn = noise(rng, 16.0, 1800, 7000) * (0.15 + breath(16.0, 2) ** 2) * (0.7 + 0.3 * wobble(rng, 16.0, 5))
    gate = [(at, 0.12, filtered(creak(rng, 1.1, 18, 34), 200, 2200)) for at in (4.2, 11.7)]
    return 0.5 * corn + 0.5 * noise(rng, 16.0, 70, 320) * (0.5 + 0.5 * breath(16.0, 3)) + mix_loop(16.0, *gate)


def dead_ground(rng: Rng) -> np.ndarray:
    """The Buffer: open wind, a cable that knocks on a mast, a generator far off."""
    open_wind = noise(rng, 16.0, 120, 700) * (0.3 + 0.9 * breath(16.0, 2)) + 0.25 * noise(rng, 16.0, 1400, 3600) * breath(16.0, 5) ** 2
    engine = 0.08 * sum(np.sin(2 * np.pi * 31 * k * times(16.0)) / k for k in range(1, 8))
    cable = [(at, rng.uniform(0.05, 0.14), struck(0.5, 880, [1, 1.51, 2.4], 0.06)) for at in np.sort(rng.uniform(0, 16, 14))]
    return open_wind + engine + mix_loop(16.0, *cable)


def mine(rng: Rng) -> np.ndarray:
    drops = [(at, rng.uniform(0.2, 0.7), sweep(0.09, 700, 1500) * decay(0.09, 0.014)) for at in rng.uniform(0, 12, 9)]
    timber = [(5.1, 0.35, creak(rng, 1.4, 9, 16))]
    return 0.8 * noise(rng, 12.0, 30, 130) * (0.6 + 0.4 * breath(12.0, 2)) + space(rng, mix_loop(12.0, *drops, *timber), 1.2, 0.7)


def high_wind(rng: Rng) -> np.ndarray:
    """On the roofs there is nothing in its way."""
    gusts = 0.4 + 0.6 * breath(12.0, 3) * (0.8 + 0.2 * wobble(rng, 12.0, 2))
    whistle = resonant(rng.standard_normal(round(12.0 * RATE)), [(980, 60, 1.0), (1320, 80, 0.6)])
    return noise(rng, 12.0, 180, 1300) * gusts + 0.25 * unit(whistle) * gusts**2


def rain_on_roof(rng: Rng) -> np.ndarray:
    drops = filtered(crackle(rng, 8.0, 160, 0.004), 90, 1500)
    return 0.6 * noise(rng, 8.0, 150, 1200) + drops


# --- From far away


def car_alarm(rng: Rng) -> np.ndarray:
    parts = []
    for index in range(12):
        parts.append((index * 0.42, 1, filtered(tone(np.full(9000, 620.0 if index % 2 else 830.0), "square"), 300, 2600) * curve(9000 / RATE, (0, 0), (0.01, 1), (0.19, 1), (9000 / RATE, 0))))
    return distant(rng, mix(5.2, *parts) * curve(5.2, (0, 1), (4.2, 1), (5.2, 0.4)), 6.5)


def subway(rng: Rng) -> np.ndarray:
    """There has not been a train for months."""
    rumble = noise(rng, 6.0, 30, 160) * curve(6.0, (0, 0), (2.8, 1), (6.0, 0))
    rails = [(1.2 + i * 0.31, 0.25, struck(0.3, 330, METAL, 0.03)) for i in range(11)]
    return filtered(mix(7.0, (0, 1, rumble), *rails), 0, 700)


def ship(rng: Rng) -> np.ndarray:
    horn = tone(curve(3.6, (0, 78), (0.4, 87), (3.2, 87), (3.6, 80)), "saw") + tone(np.full(round(3.6 * RATE), 130.8), "saw")
    return distant(rng, filtered(horn, 50, 700) * curve(3.6, (0, 0), (0.4, 1), (3.1, 0.9), (3.6, 0)), 6.0)


def gulls(rng: Rng, count: int) -> np.ndarray:
    parts = [(i * rng.uniform(0.3, 0.42), 1 - i / count * 0.5, voice(rng, 0.34, [(0, 780), (0.08, 1120), (0.34, 700)], burst(0.34), GULL, 0.35, 0.3)) for i in range(count)]
    return filtered(space(rng, mix(count * 0.42 + 1.0, *parts), 0.5, 0.5), 500, 5000)


def buoy(rng: Rng) -> np.ndarray:
    return distant(rng, mix(6.0, *[(at, gain, bell(2.5, 415, 0.5)) for at, gain in ((0, 1), (1.3, 0.6), (2.1, 0.8), (3.9, 0.5))]), 6.5)


def blow_off(rng: Rng) -> np.ndarray:
    return distant(rng, noise(rng, 3.4, 500, 5000) * curve(3.4, (0, 0), (0.1, 1), (2.4, 0.7), (3.4, 0)), 5.0)


def hymn(rng: Rng, root: float) -> np.ndarray:
    parts = []
    for index, ratio in enumerate((1.0, 1.189, 1.335, 1.189, 1.0)):
        for gain, octave in ((1.0, 1.0), (0.6, 1.5), (0.4, 2.0)):
            pitch = root * ratio * octave * rng.uniform(0.995, 1.005)
            mouth = WOMAN if octave > 1 else [(480, 120, 1.0), (900, 180, 0.5)]
            parts.append((index * 0.95, gain, voice(rng, 1.2, [(0, pitch), (1.2, pitch)], swell(1.2), mouth, 0.1, 0.12)))
    return distant(rng, mix(5.4, *parts), 7.0)


def coyote(rng: Rng, start: float) -> np.ndarray:
    yips = [(i * 0.19, 0.5, voice(rng, 0.14, [(0, start), (0.14, start * 1.5)], burst(0.14), GULL, 0.1, 0.1)) for i in range(3)]
    howl = tone(curve(2.4, (0, start * 0.8), (0.5, start * 1.55), (1.7, start * 1.45), (2.4, start * 0.9)) * (1 + 0.012 * wobble(rng, 2.4, 7)))
    return distant(rng, mix(3.4, *yips, (0.7, 1, howl * swell_curve(2.4))), 5.0)


def swell_curve(seconds: float) -> np.ndarray:
    return curve(seconds, *swell(seconds))


def pump(rng: Rng) -> np.ndarray:
    """A wind pump that still turns."""
    strokes = [(i * 1.15, 1, mix(1.0, (0, 0.8, creak(rng, 0.5, 40, 22)), (0.55, 0.6, struck(0.4, 250, METAL, 0.05)))) for i in range(4)]
    return distant(rng, mix(5.0, *strokes), 6.0)


def cowbell(rng: Rng) -> np.ndarray:
    return distant(rng, mix(3.0, *[(at, rng.uniform(0.5, 1), struck(0.5, 540, [1, 1.48, 2.7], 0.08)) for at in np.sort(rng.uniform(0, 2.4, 6))]), 4.0)


def shelling(rng: Rng, shells: int) -> np.ndarray:
    parts = [(i * rng.uniform(0.9, 1.5), rng.uniform(0.6, 1), explosion(rng)) for i in range(shells)]
    return filtered(space(rng, mix(shells * 1.5 + 2.0, *parts), 0.9, 0.7), 25, 420)


def loudspeaker(rng: Rng) -> np.ndarray:
    """Orders for people who are no longer there."""
    talk = mix(3.4, (0, 0.6, tone(np.full(13000, 700.0)) * curve(13000 / RATE, (0, 0), (0.02, 1), (0.27, 1), (13000 / RATE, 0))), (0.6, 1, radio_speech(rng)), (2.3, 0.8, radio_speech(rng)[: round(1.0 * RATE)]))
    return distant(rng, drive(talk, 1.5), 5.5)


def jets(rng: Rng) -> np.ndarray:
    roar = noise(rng, 7.0, 60, 1400) * curve(7.0, (0, 0), (2.4, 0.5), (3.0, 1), (7.0, 0))
    return filtered(roar + 0.15 * sweep(7.0, 900, 420, "saw") * curve(7.0, (0, 0), (3.0, 1), (5.0, 0), (7.0, 0)), 40, 1300)


def convoy(rng: Rng) -> np.ndarray:
    engines = sum(tone(np.full(round(8.0 * RATE), hertz) * (1 + 0.02 * wobble(rng, 8.0, 1)), "saw") for hertz in (41.0, 47.0, 52.5))
    return filtered(engines + 0.8 * noise(rng, 8.0, 60, 500), 30, 420) * curve(8.0, (0, 0), (3.5, 1), (5, 0.9), (8.0, 0))


def crumble(rng: Rng) -> np.ndarray:
    return distant(rng, mix(2.6, (0, 1, shatter(rng, 1.2, 18)), (0.5, 0.8, crackle(rng, 1.8, 40, 0.006) * decay(1.8, 0.4))), 4.5)


ONE_SHOTS: dict[str, Recipe] = {
    "brennock.far_alarm": car_alarm,
    "brennock.far_subway": subway,
    "brennock.far_glass_1": crumble,
    "brennock.far_glass_2": crumble,
    "brennock.far_shouts": lambda r: distant(r, mix(2.4, (0, 1, shout(r, 0.8, 190, 3)), (1.2, 0.8, shout(r, 0.9, 160, 3))), 4.5),
    "brennock.far_sheet": lambda r: distant(r, mix(2.0, *[(i * 0.36, r.uniform(0.5, 1), struck(0.5, r.uniform(140, 200), METAL, 0.06)) for i in range(4)]), 3.5),
    "stacks.far_ship": ship,
    "stacks.far_gulls_1": partial(gulls, count=4),
    "stacks.far_gulls_2": partial(gulls, count=7),
    "stacks.far_buoy": buoy,
    "stacks.far_steam": blow_off,
    "stacks.far_hull": lambda r: distant(r, creak(r, 3.0, 12, 26), 5.0),
    "stacks.far_hammer": lambda r: distant(r, mix(4.0, *[(i * 0.9, 1, struck(0.9, 155, METAL, 0.2)) for i in range(4)]), 5.5),
    "coldwater.far_hymn_1": partial(hymn, root=147),
    "coldwater.far_hymn_2": partial(hymn, root=131),
    "coldwater.far_coyote_1": partial(coyote, start=470),
    "coldwater.far_coyote_2": partial(coyote, start=400),
    "coldwater.far_pump": pump,
    "coldwater.far_cowbell": cowbell,
    "coldwater.far_chapel": lambda r: distant(r, mix(7.0, *[(i * 1.9, 1, bell(3.0, 175, 0.9)) for i in range(3)]), 8.0),
    "coldwater.far_chant": lambda r: distant(r, chant(r, 104), 5.0),
    "buffer.far_shelling_1": partial(shelling, shells=2),
    "buffer.far_shelling_2": partial(shelling, shells=4),
    "buffer.far_speaker_1": loudspeaker,
    "buffer.far_speaker_2": loudspeaker,
    "buffer.far_jets": jets,
    "buffer.far_convoy": convoy,
    "buffer.far_mine": lambda r: distant(r, explosion(r), 4.5),
    "buffer.far_siren": lambda r: siren(r)[: round(6.0 * RATE)] * curve(6.0, (0, 1), (5.0, 1), (6.0, 0)),
    "millrace.far_mill": lambda r: distant(r, mix(5.0, *[(i * 0.8, 0.9, mix(0.7, (0, 1, knock(r, 88, 0.05)), (0.1, 0.5, creak(r, 0.5, 30, 18)))) for i in range(6)]), 6.0),
    "millrace.far_shutter": lambda r: distant(r, mix(2.4, *[(at, g, knock(r, 140, 0.03)) for at, g in ((0, 1), (0.5, 0.7), (0.7, 0.5), (1.7, 0.8))]), 3.6),
    # Second and third takes of what every region has
    "world.distant_crows_3": again("world.distant_crows_1", 0.91),
    "world.distant_dog_3": again("world.distant_dog_1", 0.88),
    "world.distant_shots_3": lambda r: distant(r, mix(2.0, (0, 1, shot(r, 1.2, 1.2, 1.2, 0.2)), (0.9, 0.9, shot(r, 1.1, 1.2, 1.2, 0.2))), 4.0),
    "world.distant_owl_2": again("world.distant_owl", 0.88),
    "world.distant_metal_3": again("world.distant_metal_1", 1.15),
    "world.distant_helicopter_2": lambda r: helicopter(r)[::-1].copy(),
    "world.thunder_2": lambda r: noise(r, 5.5, 22, 220) * curve(5.5, (0, 0), (0.8, 0.5), (1.4, 1), (2.6, 0.4), (3.4, 0.6), (5.5, 0)) * (0.75 + 0.25 * wobble(r, 5.5, 7)),
    "world.thunder_3": lambda r: mix(4.0, (0, 0.8, noise(r, 0.5, 200, 5000) * decay(0.5, 0.05)), (0.05, 1, noise(r, 3.9, 28, 320) * decay(3.9, 0.7, 0.02))),
}

LOOPS: dict[str, Recipe] = {
    "ambience.brennock": city,
    "ambience.stacks": harbour,
    "ambience.coldwater": valley,
    "ambience.buffer": dead_ground,
    "ambience.mine": mine,
    "ambience.rooftop": high_wind,
    "ambience.rain_roof": rain_on_roof,
}
