"""Signed distances in pixels: negative inside a shape, positive outside."""

import math

import numpy as np


def turned(x, y, degrees: float):
    """Coordinates in a frame that is rotated clockwise on screen."""
    c, s = round(math.cos(math.radians(degrees)), 9), round(math.sin(math.radians(degrees)), 9)
    return x * c + y * s, y * c - x * s


def circle(x, y, cx, cy, radius):
    return np.sqrt((x - cx) ** 2 + (y - cy) ** 2) - radius


def ellipse(x, y, cx, cy, rx, ry):
    """Close to a true distance near the edge, which is all the painter needs."""
    u, v = (x - cx) / rx, (y - cy) / ry
    length = np.sqrt(u * u + v * v)
    slope = np.sqrt((u / rx) ** 2 + (v / ry) ** 2)
    return (length - 1.0) * length / np.maximum(slope, 1e-6)


def box(x, y, cx, cy, width, height, radius=0.0):
    dx = np.abs(x - cx) - width / 2.0 + radius
    dy = np.abs(y - cy) - height / 2.0 + radius
    outside = np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2)
    return outside + np.minimum(np.maximum(dx, dy), 0.0) - radius


def segment(x, y, ax, ay, bx, by, start, end=None):
    """A line from a to b that is `start` thick at a and `end` thick at b (radii)."""
    end = start if end is None else end
    dx, dy = bx - ax, by - ay
    along = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0.0, 1.0)
    distance = np.sqrt((x - ax - along * dx) ** 2 + (y - ay - along * dy) ** 2)
    return distance - (start + (end - start) * along)


def polygon(x, y, points):
    inside = np.zeros(np.broadcast(x, y).shape, dtype=bool)
    nearest = np.full(inside.shape, 1e9)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1], strict=True):
        nearest = np.minimum(nearest, segment(x, y, ax, ay, bx, by, 0.0))
        if ay != by:
            crosses = (y < ay) != (y < by)
            inside ^= crosses & (x < ax + (y - ay) * (bx - ax) / (by - ay))
    return np.where(inside, -nearest, nearest)


def joined(distances, soft):
    """Several shapes under one skin: where they meet, the corner is filled over `soft` pixels."""
    result = distances[0]
    for other in distances[1:]:
        share = np.clip(0.5 + 0.5 * (other - result) / soft, 0.0, 1.0)
        result = other + (result - other) * share - soft * share * (1.0 - share)
    return result
