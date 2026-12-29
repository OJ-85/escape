"""The pattern behind fog, puddles and the wear of the ground. Never shown as it is."""

import numpy as np

from .. import noise
from ..registry import sprite


@sprite("fx.weather_noise", 256, 256, lit=False)
def weather_noise(c):
    """Red is broad and soft, green is fine. Both join at the edges and are spread evenly."""
    for channel, (cell, octaves) in enumerate(((64, 4), (32, 5))):
        field = noise.fbm(256, 256, cell, 5011 + channel * 97, octaves)
        order = np.argsort(field, axis=None, kind="stable")
        ranks = np.empty(order.size)
        ranks[order] = np.arange(order.size) / (order.size - 1)
        # Half way to a flat spread: every value is used, and the middle stays the most common.
        c.colour[..., channel] = ranks.reshape(256, 256) * 0.6 + field * 0.4
    c.colour[..., 2] = 0.5
    c.alpha[:] = 1.0
