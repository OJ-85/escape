# The Crawler

The arms drag the body. The second trailing leg uses the same torn trouser painting as the first, with a different resting angle. In darkness the Crawler shows the fingers from the ends of its two forearm paintings. They catch a little reflected light against dark asphalt. A torch still reveals the entire animal without starting a fight.

![A staged grab beside the sedan in Godot](../../tools/artrender/crawler/ambush.jpg)

The car-side sequence above uses the running Crawler rig, the sedan and the asphalt tile. The first hand moves before the second. At 70 ms the hand has moved and the torso is still hidden. The body starts to emerge about 118 ms into the 350 ms wind-up. The separate yard scenarios use a live ambush, a dodge, a miss, a fatal interruption and a torch. The picture check is visual. Player reaction times have yet to be measured.

## Game events

The [animation binding rule](../art/animation.md) puts the new event connections in the Crawler feature. Dormancy selects `hidden`. A special attack selects `grab` and uses the existing time to contact. A normal bite keeps `attack`. Each bite during a successful hold restarts the head movement on the actual bite tick. The natural 0.8 s loop stretches across the 0.9 s bite interval. When the special ends, the rig distinguishes a miss from a released grip. Stagger or death takes priority. No changes to targets, placement, speed, collision, hold rules or damage.

![All 24 tracks in isolation in the motion sandbox](../../tools/artrender/crawler/strip.jpg)

The strip sampler shows each track alone, without the concealment, base gait or timing supplied by the actor. Across four strikes, maximum reach was within 15 ms of contact. The 32-sample strips report a low rate for idle, sleep, search and hidden. A separate 60 Hz check found no half-second freezes. The checker infers foot contact during a drag and reports 29 cm on the walk and 36 cm on the run. Both legs trail the hips through all 65 measured phases of each gait.

## Optional render

![All 24 movements in a separate Godot checkout](../../tools/artrender/crawler/optional.jpg)

The [release scope](../art/proof_scope.csv) keeps the puppet in both builds. A separate Blender model shares the keys, adds fingers and bends the elbows and knees. It renders all 740 poses in both sizes. The five-second sleep uses separate leg and body sheets to keep within the texture height limit. The remaining poses use a single layer for the overlapping arms, face and clothes. The dormant preview contains only fingers. Validation covered 225 file and clip records. The four rendered strikes came within 28 ms of contact. The injured legs drag 61 cm per walk cycle and 73 cm per run or chase cycle. The release web export remains 10.98 MB above the pre-proof baseline.

Use the [renderer environment](art_render.md) and a fresh output directory outside the release checkout.

```sh
python3 tools/artrender/crawler/tracks.py
make import validate
make unit scenario FEATURE=art
make unit scenario FEATURE=infected_types
python3 tools/art/motion/motion.py crawler grab build/crawler-grab
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/crawler/preview.py ../crawler-review
python3 tools/validate/check_art_render.py ../crawler-review
```

Append clip names after the output directory to expose selected movements. To inspect the sheets in Godot, copy the output's `assets`, `content` and `tools` into a disposable checkout, run `make import` there and repeat the motion command.
