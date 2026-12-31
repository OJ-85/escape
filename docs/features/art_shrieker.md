# The Shrieker

The arms close around the chest, one shoulder opens, then the ribs spread. Five curved ribs on each side follow the torso socket. Short, uneven fronts of air move inward in gold. At the scream they start again at the body and move outward in red with a pale wake. The direction, the spacing and the dark edge keep the warning legible without sound or a colour cue. The seven-metre outer limit is a visual effect. The noise still uses the original hearing rules.

![Six frames captured in Godot near the right edge](../../tools/artrender/shrieker/air.jpg)

These staged frames use a 512 × 288 view. The actor is 42 pixels from the right edge. Part of the warning is clipped and the inward arcs are visible at 100 ms. In a separate live encounter ten metres away, the automated player saw the mark with more than 900 ms of the 1.1 s wind-up left. A stagger after another 600 ms cancelled the warning before the scream. This checks visibility and timing in the game. It does not measure human reactions.

## Movement

The first 60 percent of `special` uses the standalone breath keys. The rig stretches them to the existing wind-up and holds the open pose during the 1.4 s scream. The ribs move slightly with the air. When the Shrieker backs away from the player, the dedicated retreat gait plays backwards with distance. Stopping, changing direction or leaving the chase releases it. Broken legs keep the injury gait.

![Six samples of each puppet movement in the motion sandbox](../../tools/artrender/shrieker/strip.jpg)

The previous right-hand swipe reached on time but the other hand travelled farther 73 ms late. The new swipe reaches within 2 ms of the hit in the strip. All four strikes are within 14 ms. On walk, run, climb and retreat the sampled feet drift less than a millimetre while planted. The crawl drags deliberately and reports 32 cm. The 32-sample strips report a low rate on idle, sleep, search, crawl and special. A separate 60 Hz check found no half-second stalls in the tracks. The hold on the scream is deliberate.

## Reproduce the review

The [approved release](../art/proof_scope.csv) keeps the Shrieker on its puppet. The [Blender environment](art_render.md) can render the 25 movements in a separate directory. Append clip names to limit a run. Use a fresh output directory outside the release checkout.

```sh
python3 tools/artrender/shrieker/tracks.py
make import validate
make unit scenario FEATURE=art
make unit scenario FEATURE=infected_types
python3 tools/art/motion/motion.py shrieker special build/shrieker-special
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/shrieker/preview.py ../shrieker-review
python3 tools/validate/check_art_render.py ../shrieker-review
```

Copy the output's `assets`, `content` and `tools` into a disposable checkout, run `make import` there and repeat the motion command. The separate render has 739 poses. All 626 files and clip records passed validation. The maximum reach error was 25 ms and the crawl dragged 70 cm. The motion sandbox shows the model's ribs without the gameplay overlay.

![The optional sheets in the running review project](../../tools/artrender/shrieker/optional.jpg)
