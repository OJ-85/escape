"""Answers to the player's hands in a fight: a charge that is full, a parry, no breath left."""

import numpy as np
from sounds import METAL, Recipe, Rng, click, hit, whoosh
from sounds_things import many
from synth import curve, mix, noise, struck


def ready(rng: Rng) -> np.ndarray:
    """A short, bright tick, like a catch that snaps in."""
    ring = struck(0.22, 1850 * rng.uniform(0.96, 1.04), METAL, 0.035)
    return mix(0.24, (0, 0.9, click(rng, 1500)), (0.004, 0.5, ring))


def parry(rng: Rng) -> np.ndarray:
    """Steel on bone, with a ring that a plain block does not have."""
    ring = struck(0.8, 980 * rng.uniform(0.95, 1.06), METAL, 0.15)
    high = struck(0.6, 2300 * rng.uniform(0.96, 1.05), METAL, 0.08)
    return mix(0.8, (0, 0.8, hit(rng, 1, 0.5, 0)), (0.002, 0.8, ring), (0.002, 0.35, high))


def gasp(rng: Rng) -> np.ndarray:
    """One sharp breath in, and a shorter one out."""
    drawn = noise(rng, 0.26, 900, 4200) * curve(0.26, (0, 0), (0.17, 1), (0.26, 0))
    let_go = noise(rng, 0.3, 350, 2200) * curve(0.3, (0, 0), (0.05, 1), (0.3, 0))
    return mix(0.62, (0, 0.9, drawn), (0.3, 0.6, let_go), (0, 0.1, whoosh(rng, 0.25, 600, 2500)))


ONE_SHOTS: dict[str, Recipe] = {
    **many("combat.ready", 2, ready),
    **many("combat.parry", 2, parry),
    **many("player.gasp", 2, gasp),
}
