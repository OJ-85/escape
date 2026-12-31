# The Den Mother

Five faces swell out of the bone while she sleeps in the roots. At two thirds health, two collapse into holes and a seam opens down the back. At one third only one face is left. Light blisters the seam and throws off steam. The wall opens it wider. Wires still come out when her existing behaviour cuts power at 40 percent, independently of the visible thirds.

![Health in thirds, light and split and wiring, the fall at two-second intervals, brood leaving a growth](../../tools/artrender/den_mother/phase.jpg)

These are staged views in Godot with the same pose across the top row. From left to right the second row shows light, a wall opening and torn wiring. The third follows the six-second fall. The last row shows a brood Husk growing out of the nest over 1.5 seconds. The eggs stay behind as it moves. Three small nodules on its back, pale cloth and a smaller build distinguish it on the existing Husk sheet. Its collisions and ability to fight are unchanged.

## Timing

The charge starts on the last beat of the wind-up. Its stride follows distance and ends on impact. The wall reaction can give way to the exposed stance. Waking and calling can be interrupted so a warning never waits behind them. A fatal hit cuts straight to the long fall. The final pose holds without the idle breathing loop.

![Six frames per track in the Godot motion sandbox](../../tools/artrender/den_mother/strip.jpg)

The 31 puppet tracks include alternatives for later encounters. The fight uses the long death. The three short deaths remain available in the sandbox. Nothing adds a knockdown to this fight. Walk, run and charge drifted under a millimetre during stance in the motion tool. All five reach errors were within 23 ms. Eleven long movements raised rate warnings on the 32-sample strips. Testing the tracks at 60 Hz found a one-second pause in the sleeping pose. The revised tracks pass the half-second stall check.

## Reproduce the review

Run the motion command under a display. For the separate model use the [Blender setup](art_render.md) and a fresh output directory outside the release checkout.

```sh
python3 tools/artrender/den_mother/tracks.py
make import validate
make unit scenario FEATURE=den_mother
python3 tools/art/motion/motion.py den_mother charge_ready build/mother-charge
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/den_mother/preview.py ../mother-review
python3 tools/validate/check_art_render.py ../mother-review
```

Copy the output's `assets`, `content` and `tools` into a disposable checkout, import and repeat the motion command. The larger camera fits the boss at the usual 128 pixels per metre. The 1,145 poses passed the motion checks with a maximum reach error under 24 ms. All 280 file and clip records validated. The optional sheets show the model by itself, without the live damage effects. They are outside the [approved pack](../art/proof_scope.csv).

![Optional model in the running Godot review project](../../tools/artrender/den_mother/optional.jpg)
