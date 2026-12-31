"""Use the worker's existing fall rig, pitching backwards about the hips."""

import bpy  # Register mathutils before importing the model.

from camera import ROOT
from proof import Player
from render import render


class Falls(Player):
    clips = {"dead_back": Player.clips["dead"]}


if __name__ == "__main__":
    render(ROOT, Falls, "player", "art_07", list(Falls.clips))
