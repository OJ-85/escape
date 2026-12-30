"""Moving through a den: wading, landing at the bottom of a drop, and the old pump."""

import numpy as np
from sounds_infected import bubbles, splash, thud
from synth import curve, filtered, mix, noise, struck, unit, wobble

Rng = np.random.Generator
IRON = [1.0, 2.32, 3.17, 4.61, 6.13]


def wade(rng: Rng) -> np.ndarray:
    """A leg pushes through knee-deep water, and the walls answer."""
    push = filtered(noise(rng, 0.6, 200, 2400), 0, 1800) * curve(0.6, (0, 0), (0.12, 1), (0.6, 0))
    return mix(0.9, (0, 0.6, unit(push)), (0.08, 0.8, splash(rng, 0.45)), (0.3, 0.3, bubbles(rng, 0.5, 6, 300, 900)))


def landing(rng: Rng) -> np.ndarray:
    """Two feet on concrete, loose stones after them."""
    parts = [(0.0, 1.0, thud(0.4, 120, 42, 0.06)), (0.03, 0.8, thud(0.3, 150, 50, 0.04))]
    for start in np.sort(rng.uniform(0.12, 0.7, 7)):
        parts.append((start, rng.uniform(0.08, 0.25), struck(0.12, rng.uniform(900, 2400), IRON, 0.012)))
    return mix(1.0, *parts)


def pump(rng: Rng) -> np.ndarray:
    """It coughs, catches, and the water starts to move."""
    parts = []
    at, gap = 0.0, 0.5
    while at < 3.4:
        parts.append((at, 0.9, thud(0.25, 130, 48, 0.05)))
        parts.append((at + 0.03, 0.3, struck(0.3, 310, IRON, 0.05)))
        at += gap
        gap = max(gap * 0.82, 0.13)
    flow = noise(rng, 4.4, 150, 1500) * np.clip(wobble(rng, 4.4, 9) * 0.4 + 0.8, 0, 1.4)
    flow = unit(flow) * curve(4.4, (0, 0), (1.6, 0.2), (3.2, 1), (4.4, 0))
    return mix(4.5, *parts, (0, 0.7, flow), (1.5, 0.4, bubbles(rng, 2.6, 30, 180, 700)))


ONE_SHOTS = {
    "dens.splash": wade,
    "dens.landing": landing,
    "dens.pump": pump,
}
LOOPS = {}
