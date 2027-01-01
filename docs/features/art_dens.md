# A living den

![Clinic under Ward Street before and after, in the player's beam](../../tools/artrender/dens/clinic.jpg)

The beat follows the sound. The loop has two 1.15 second cycles, each with a quieter second stroke 260 ms after the first. The mixer varies the pitch, so the heart reads the current position of its own playing voice. Silent and fixed-rate runs use elapsed simulation time. The roots stay planted while their colour changes. Below half on the flashes setting, their colour stays still and the muscle moves at 23% amplitude.

![The heart, bloom, threads, wall, cocoon and plug every 200 ms](../../tools/artrender/dens/den_motion.jpg)

Six separate petals pivot out of the bloom. Each patch of growth samples direct light on its own level every 150 ms. The light meter checks the beam and intervening walls. Threads and tubes pull back faster than they spread. A walk or sprint within two metres gives the threads a short tremor. The calmer setting also slows these movements and reduces their amplitude. Picked blooms leave a socket. Loading a harvested patch goes straight to the socket.

## Contact

![Shot crossing the heart followed by a cut in the clinic](../../tools/artrender/dens/cut.jpg)

The heart has no health bar. Intersecting shot traces and active melee arcs on the same level give it a brief recoil and a spray of blood. Only the existing cut interaction takes it out. A temporary geometry check reads the live swing sector. The heart stays outside the combat collision layers.

## Models

![Old and new den props at game scale with three hideout props for comparison](../../tools/artrender/dens/nest.jpg)

![The new parts at dusk, by torch and in grey](../../tools/artrender/dens/light.jpg)

The [Blender recipe](../../tools/artrender/dens/nest.py) builds 20 replacements and a petal. All 84 hashes matched after a second render. In the ART-04 environment run

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 \
    .tools/artrender/bin/python tools/artrender/dens/nest.py
make import
.tools/godot/godot --rendering-method gl_compatibility --fixed-fps 60 \
    --resolution 200x650 res://tools/artrender/dens/review.tscn
make unit scenario FEATURE=dens
```

The staged strip goes to `build/den_motion.png`. For live play use `--sandbox=dens/clinic`. Toggle the torch or throw a breaker and let it trip.

One fringe hangs at the lower edge of a long wall with flooring in front. It follows the chunk when it unloads. The laundry, hanging sheet and yellow hat live under `dens/brennock` for the demo cut. Testing the cut on the den manifest removed those three sets, leaving 72 records.

In the clinic with the dummy audio driver at normal game speed, the heart tracked its pitched voice for five cycles. Comparing just after the heart update gave the same phase on 142 frames. This does not measure output latency.
