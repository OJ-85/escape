# The Husk in Millrace

Nine movements in the [approved pack](../art/proof_scope.csv) now have a common wardrobe. The run leads with one shoulder and trails the opposite foot. The climb puts alternate hands above the head. Idle, walk, chase, attack, stagger and both falls keep their ART-07 timing. The extra slow, uneven shamble uses the puppet below the regular walk.

![Thirty walkers in Godot](../../tools/artrender/husk/crowd.jpg)

At 1.2 m/s, the thirty identities from `millrace.0` to `millrace.29` gave 30 phases, 30 builds and 27 distinct combinations of head, top and trousers. Seven garments appeared in that street. The wardrobe mixes all eight, including the green mill flannel and blue river coat, with five separate heads and three trouser colours. Two base tops share dyes. The legs share one cut. The hairstyle and cap fit a common crop at each frame. See the [wardrobe notes](art_frames.md) for the distinction between dyed and painted clothes.

![Two resolutions, eight outfits, four poses](../../tools/artrender/husk/outfits.jpg)

In the seven-metre torch check the pale fingers and forehead stand out against the coat. The cone misses the other two faces. This is a visual check in Godot at both texture sizes.

![Torch at seven metres](../../tools/artrender/husk/torch.jpg)

## Motion review

All 28 movements have tracks. Six of the remaining 19 renders belong to the desktop expansion. Thirteen are deferred. Keep the 21 painted pieces for these actions. Switching to a puppet can still change the apparent volume of the coat and head. The existing brain controls when to attack, search, sleep or crawl. The rig also supplies the second attack, feeding, reaching, injuries and blast fall for callers. It does not create new decisions or damage events. Directional hit selection belongs to ART-24.

![Six samples of each movement in Godot](../../tools/artrender/husk/strip.jpg)

Rebuild from the [renderer environment](art_render.md) after the ART-07 base clips. Reapply the heads after any change to the original seven. The renderer verifies every neck socket before replacing its crop.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/husk/husk.py
python3 tools/artrender/husk/tracks.py
make import validate
make unit scenario FEATURE=art
python3 tools/art/motion/motion.py husk climb build/husk-climb
make export-web
python3 tools/artrender/pack.py
```

All strips were checked. The motion tool samples each puppet track 32 times, which flags the rate of the long sleep, search, reach, feed, crawl and hanging-arm loops. The unit test separately samples those at 60 Hz and checks for half-second freezes. The crawl intentionally drags the boots behind the hips. The checker infers a planted foot from backward motion and reports 17 cm of slide. The combat scenario checks the limp and the unit test checks both boots through 65 phases. The nine baked clips had no rate, seam, contact or slide flags.

## ART-07 size review

The complete pack contains 30 clips and 671 poses. On Linux with software OpenGL, loading all 135 sets of colour, normal and shine maps increased texture allocation by 224.70 MB at full size and 56.12 MB at browser size. Loading took 1.11 and 0.25 seconds respectively. The first playable Millrace frame took 4.00 seconds with 162.47 MB in textures.

Before splitting the exports the browser included both resolutions. Startup reached 87.33 MB, up 29.68 MB over the 57.65 MB baseline. This crosses the 24 MB review point. Exclude unused desktop sheets before adding more pictures. Keep the existing 30 MB ceiling.

The [ART-07 crowd benchmark](art_proof.md) draws 150 walkers at 960×540. A first comparison favoured the puppets, 17.24 ms against 17.94 ms averaged across two medians. With the other jobs finished, I ran the same test eight times in the order old, new, new, old, new, old, old, new. The four puppet medians were 16.47, 16.34, 19.82 and 19.21 ms. The new ones were 16.43, 16.33, 18.07 and 18.16 ms. Mean medians were 17.96 and 17.25 ms, with mean 95th percentiles of 26.35 and 23.67 ms. The difference is small relative to run-to-run variation. This measures software rendering of the proof outfits, without AI or a hardware GPU.
