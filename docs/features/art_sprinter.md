# The Sprinter

The head drops twice in a stride. It falls furthest on the second step, when the right boot has less time to catch the weight. The chase stance pulls the arms back over the distance-driven run. The Husk rolls a shoulder and keeps more weight between its feet.

![Sixteen evenly spaced phases at 45 pixels in Godot](../../tools/artrender/sprinter/outline.png)

The three columns show one cycle each. This is a visual comparison. Recognition by players has yet to be tested.

## In the game

The [approved pack](../art/proof_scope.csv) keeps the Sprinter on its puppet. All 29 movements have tracks. They keep the existing idle, sleep and injured crawl. The four tops, three heads and two pairs of legs can give 24 combinations. The burst and rest cycle, speed, collision and hit timing stay with the existing brain. The attack winds up, lunges and braces on the outside boot. There is no separate AI decision to overshoot, vault or leap. The standalone skid, vault and leap are available in the motion sandbox.

![Six poses per movement from the running game](../../tools/artrender/sprinter/strip.jpg)

In the Godot strips the largest planted-foot travel was 2.36 cm or less on walk, run and climb. Maximum reach was within 11 ms of contact in the two attacks, leap and door strike. Injured legs drag by design. The checker reports 32 cm on the crawl and the test checks that the feet stay behind the hips. The 32-sample strips report a low rate on idle, sleep, search, feed, crawl and arm loss. A separate 60 Hz check found no half-second freeze in these loops. The web export added 10.98 MB to the pre-proof baseline across the whole pack.

## Reproduce the review

Run the following from the repository root with the [renderer environment](art_render.md). The last three commands create and verify a separate project overlay. Choose a new directory outside the release checkout.

```sh
python3 tools/artrender/sprinter/tracks.py
make import validate
make unit scenario FEATURE=art
python3 tools/art/motion/motion.py sprinter run build/sprinter-run
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/sprinter/preview.py ../sprinter-review
python3 tools/validate/check_art_render.py ../sprinter-review
PYTHONPATH=tools/art/motion python3 tools/artrender/sprinter/check_preview.py ../sprinter-review
```

Copy the overlay's `assets`, `content` and `tools` directories into a disposable checkout, run `make import` there and repeat the motion command. To limit rendering, append clip names after the output directory. The preview shares the action keys with the puppet and adds height, joint bends, foot contact and secondary motion. Each layer uses the union of the costume crops so a change of clothes keeps the same origin. The preview sheets go in neither release build.

![Four tops in the separate Godot review project](../../tools/artrender/sprinter/outfits.jpg)

The separate run produced 855 poses. All 2,118 files and clip records passed the render validator. The wardrobe check found distinct paintings with matching crop dimensions at both resolutions. The largest strike offset was 18 ms. The two boots in the injured crawl stay back and drag the full 70 cm of the cycle. This is the one slide warning in the render.
