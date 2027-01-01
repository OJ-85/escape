# The hideout at work

![The generator with the switch off, on and nearly empty](../../tools/artrender/hideout/power.jpg)

These are crops of the same room in the hideout night sandbox at noon. The fuel bar stays visible even when the generator stops. With power, the housing shakes, the exhaust smokes and the green pilot comes on. At a tenth of a tank or less an amber triangle replaces the round light. A power cut stops the motor even if the switch is still on.

![Three old rows and then the replacements, extra trap parts and familiar props at play size](../../tools/artrender/hideout/room.jpg)

The new stash has a pair of steel straps and a yellow catch. The bench carries a vice and a spanner. A map and pinned papers distinguish the hideout board from a notice with just one slip.

![Dusk, flashlight and grey memory](../../tools/artrender/hideout/light.jpg)

## Motion

![A frame every 50 ms showing the motor, lamp, stove, four traps and radio](../../tools/artrender/hideout/heat.jpg)

The UV tubes warm in about half a second and cool in a sixth. Only the picture eases in. The world light and its effect on the infected still follow the switch and power immediately. The stove burns while cooking can progress. The dial on the radio sits under the existing call light, which pulses when a listener is close.

The jaws snap shut on a scrap of cloth. The spikes kick up, the fire trap flares, and the shock trap arcs. A used trap keeps the cloth until rearmed, even across a save. The shock trap can fire indefinitely, so it sheds the cloth. Its pilot returns when the cooldown ends and the generator can supply a pulse.

## Reproduction

Use the ART-04 environment. The 20 models produced identical hashes on a second render with Blender 5.3.1. The review scene stages the same drawing code, shortening the time between fuel changes and trap releases.

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 \
    .tools/artrender/bin/python tools/artrender/hideout/room.py
make import
python3 tools/validate/check_art_render.py
.tools/godot/godot --rendering-method gl_compatibility --fixed-fps 60 \
    --resolution 140x928 res://tools/artrender/hideout/review.tscn
make unit scenario FEATURE=hideout
make unit scenario FEATURE=crafting
```

The strip is written to `build/heat.png`. For a live check, run the hideout sandbox, claim it, add fuel and start the generator. Toggle it again or wait for the warning near empty.
