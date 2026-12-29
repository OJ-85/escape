"""Light shapes for PointLight2D, and the small particles. None of them are lit themselves."""

import numpy as np

from ..noise import smooth
from ..registry import sprite
from ..shapes import circle, segment


@sprite("fx.light_round", 512, 512, lit=False)
def light_round(c):
    """A lamp: bright close by, with a long quiet tail."""
    distance = np.sqrt(c.x**2 + c.y**2) / 256
    fall = np.clip(1.0 - distance, 0.0, 1.0)
    c.alpha[:] = 1.0
    c.colour[:] = (fall * fall * (0.35 + 0.65 * fall))[..., None]


@sprite("fx.light_cone", 1024, 1024, pivot=(512, 512), lit=False)
def light_cone(c):
    """A torch pointing right from the centre, with a hot middle and the rings of a cheap lens."""
    distance = np.sqrt(c.x**2 + c.y**2)
    along = c.x / np.maximum(distance, 1.0)  # cosine of the angle off the axis
    spread = smooth((along - 0.875) / 0.085)
    hot = smooth((along - 0.965) / 0.035)
    fall = np.clip(1.0 - distance / 505, 0.0, 1.0)
    near = np.clip(distance / 60, 0.0, 1.0)
    ring = 1.0 + 0.10 * smooth(1.0 - np.abs(along - 0.952) / 0.012)
    glow = np.clip(1.0 - distance / 90, 0.0, 1.0) ** 2 * 0.25
    c.alpha[:] = 1.0
    beam = spread * (0.45 + 0.55 * hot) * ring * fall * (0.30 + 0.70 * fall) * near
    c.colour[:] = np.clip(beam + glow, 0.0, 1.0)[..., None]


@sprite("fx.particle_soft", 64, 64, lit=False)
def particle_soft(c):
    fall = np.clip(1.0 - np.sqrt(c.x**2 + c.y**2) / 31, 0.0, 1.0)
    c.colour[:] = 1.0
    c.alpha = smooth(fall) * (0.6 + 0.4 * c.noise(16, 3))


@sprite("fx.particle_drop", 32, 32, lit=False)
def particle_drop(c):
    """Particles that fly point down, because the engine turns the y axis along their path."""
    c.colour[:] = 1.0
    c.alpha = np.clip(0.5 - segment(c.x, c.y, 0, -7, 0, 5, 1.5, 5.0) / 1.5, 0.0, 1.0)


@sprite("fx.particle_spark", 16, 64, lit=False)
def particle_spark(c):
    c.colour[:] = 1.0
    c.alpha = np.clip(0.5 - segment(c.x, c.y, 0, -26, 0, 26, 0.6, 2.6) / 3.0, 0.0, 1.0)


@sprite("fx.particle_chip", 32, 32, lit=False)
def particle_chip(c):
    c.colour[:] = 1.0
    c.alpha = np.clip(0.5 - c.rough(circle(c.x, c.y, 0, 0, 7), 5, 9), 0.0, 1.0)
