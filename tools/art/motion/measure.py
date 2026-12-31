"""Measure sampled poses in metres. Puppet sockets are 2D and have no ground flag."""

import math
import re
from pathlib import Path


def distance(a: list, b: list) -> float:
    return math.dist(a[:2], b[:2])


def gap(a: dict, b: dict) -> tuple[float, str]:
    return max(((distance(a[k], b[k]), k) for k in a.keys() & b.keys()), default=(0.0, ""))


def slip(poses: list, stride: float) -> float | None:
    if stride <= 0:
        return None
    worst = None
    for foot in (k for k in poses[0] if k.startswith("foot")):
        points = [pose[foot] for pose in poses]
        # With no heights, infer stance from backwards travel relative to the hips.
        if len(points[0]) > 3:
            floor = min(p[3] for p in points)
            contact = [p[3] <= floor + 0.005 for p in points]
            steps = [c and contact[(i+1) % len(contact)] for i, c in enumerate(contact)]
        else:
            steps = [b[0] <= a[0] for a, b in zip(points, points[1:] + points[:1])]
        n = len(points)
        first = steps.index(False) + 1 if False in steps else 0
        planted = []
        for i in range(first, first + n):
            if not steps[i % n]:
                planted = []
                continue
            if worst is None:
                worst = 0.0
            for j in (i, i + 1):
                x, y = points[j % n][:2]
                world = (x + stride * j / n, y)
                if not planted or planted[-1] != world:
                    for before in planted:
                        worst = max(worst, math.dist(world, before))
                    planted.append(world)
    return worst


def measure(name: str, clip: dict) -> dict:
    poses, seconds = clip["poses"], clip["seconds"]
    ticks = len(poses) - int(not clip["loop"])
    if ticks <= 0 or seconds <= 0:
        raise ValueError(f"{name}: insufficient samples or duration")
    drift = slip(poses, clip["stride"])
    seam = None
    if clip["loop"]:
        steps = [gap(a, b)[0] for a, b in zip(poses, poses[1:])]
        seam = gap(poses[-1], poses[0])[0] - max(steps, default=0.0)
    lag = None
    if clip["strike"]:
        reach = [max((p[0] for k, p in pose.items() if k.startswith("hand")), default=-1)
                 for pose in poses]
        if max(reach) <= 0:
            raise ValueError(f"{name}: strike has no hand")
        lag = (reach.index(max(reach)) / ticks - clip["strike"]) * seconds
    fps = min(clip["fps"] or math.inf, ticks / seconds)
    flags = []
    if drift is not None and drift >= 0.03:
        flags.append("slide")
    if seam is not None and seam > 1e-6:
        flags.append("loop")
    if lag is not None and abs(lag) > 0.05:
        flags.append("strike")
    if fps + 1e-6 < (12 if name.startswith("idle") else 24):
        flags.append("rate")
    return dict(slide_m=drift, seam_excess_m=seam, strike_error_s=lag, samples_per_s=fps,
                seconds=seconds, frames=len(poses), stride_m=clip["stride"], flags=flags)


def bindings(root: Path, rig: str) -> dict[str, str]:
    if rig != "player":
        return {}
    traversal = (root / "game/traversal/traversal_component.gd").read_text()
    pairs = re.findall(r'TraversalMove\.(\w+):\s*&"(\w+)"', traversal)
    takedown = (root / "game/stealth/stealth_takedown.gd").read_text()
    if match := re.search(r'ArtRig\)\.play\(&"(\w+)"', takedown):
        pairs.append(("takedown", match[1]))
    return {action.lower(): used for action, used in pairs if action.lower() != used}


def audit(clips: dict, borrowed: dict) -> dict:
    # No transition graph is required by the rig format. Include every possible cut.
    result = {key: measure(key, clip) for key, clip in clips.items()}
    for key, clip in clips.items():
        cuts = {}
        for target, following in clips.items():
            if key == target:
                continue
            first = following["poses"][0]
            stop, joint = gap(clip["poses"][-1], first)
            worst, at = max((gap(pose, first) for pose in clip["poses"]))
            cuts[target] = {"end_m": stop, "joint": joint, "pop": stop > 0.06,
                            "interrupt_m": worst, "interrupt_joint": at, "interrupt_pop": worst > 0.06}
        result[key]["to"] = cuts
    return {"clips": result, "borrowed": borrowed}
