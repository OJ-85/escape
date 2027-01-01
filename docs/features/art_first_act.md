# Millrace at the bridge

ART-59 is a play gate. Olli plays the demo and decides whether to accept the first act and whether to continue into the other regions. Keep the packs, the film and both [ART-01 surveys](art_capture.md) outside Git. The store [content survey](../store/disclosure.md) is a draft for review before distribution.

## What the drive through town showed

The trip uses the demo test pack at the end of ART-58, seed 1, starting at the line depot. The bot takes no damage. It runs at a fixed 60 ticks per second. The camera restores the ordinary 384 cone rays and 96 near rays before the first tick. It records a 960 × 540 picture every twentieth tick. At 24 fps the silent film runs eight times as fast as play. Use the individual movement strips to judge timing. The bot can navigate in darkness without switching on its torch. For a lit view of the clinic see [the den review](art_dens.md).

**The first night.** Heat, load and fuel had the old flat tracks and faint captions. A power cut looked just like a generator running at zero load unless you read the small number. The new tracks have fifths, bright ends and diagonal strokes while the power is off. A triangle matches the warning on the running generator at or below ten percent. The shared threshold uses the actual fraction in the tank. The display checks the supply even if no watts are being drawn.

![Day and night in the hideout, original at left and revised at right](../../tools/art/capture/first_act/night.jpg)

![No power, normal supply and reserve fuel in the game theme and in high contrast](../../tools/art/capture/first_act/gauges.png)

**Rain on the second morning.** Rows of the same puddle followed the player from the church towards the relay. The shader now bends the hollows with two broader samples already used for ground patches. Their locations are fixed in the world. The rain still decides how full they get. The cover map still keeps them out of buildings.

![The same five bodies in the rain, before above and after below](../../tools/art/capture/first_act/rain.jpg)

On this 960 × 540 test road, hide the actors and air layer and subtract wet luminance from dry. Compare the overlapping pixels with the same image moved one noise period (11 m or 352 pixels). Horizontal and vertical correlations fell from 0.38 and 0.39 to −0.08 and −0.01. The average change in brightness stayed close to 23 levels out of 255. The wet street, dusk and lightning pictures in the golden suite check the new shapes under real lamps.

## What still uses the earlier art

- The [approved pack](../art/proof_scope.csv) has 21 player and nine Husk clips, 671 poses at each resolution. The other movements keep their jointed sprites. A change of body volume can still show when switching between formats. Named survivors share a skeleton and wardrobe cuts until ART-68. Later regions still have their original landmarks.
- The traversal names still differ in two places. Zipline selects the dedicated zip clip. The roll uses the [shoulder roll](art_movement.md) that also plays on a dodge. The six old substitutes found at ART-06 have been replaced. The [paired movements](art_paired.md) use the gameplay clock.
- Death settles to a single final picture. Static holds also occur while injecting, grieving and waiting for the other actor in a takedown. Across 276 isolated puppet tracks, sampling the interpolated offsets at 60 Hz found no entirely still track. The longest unchanged stretch was 0.4 seconds in the receiving side of a roof drop. The default 32-sample strips flag 84 long tracks for rate. Five leg-drag tracks trip the planted-foot check, including the Crawler moving on its arms. These flags remain visible in the report.

## Checks for the gate

Compare against the [ART-07 baseline](art_proof.md), commit `beae174`. Use decimal MB and count all index files for web startup. The full Linux pack grew from 91,733,048 to 154,100,876 bytes. Web startup grew from 57,645,620 to 81,513,845 bytes. This leaves only 131,775 bytes before the 24 MB review point. The packed web game loaded all 135 sets of half-size colour, normal and shine maps and no full sheets.

The [motion check](art_motion.md) reported no flags on the 30 rendered clips. Worst planted travel was below 0.15 mm in the sampled gaits. No loop seam exceeded its largest internal step. Peak strike reach was within 8 ms. Measuring the first frame across the cuts in the proof scene gave at most 4.90 cm at 24 Hz (67 cuts) and 0.43 cm at 60 Hz (65 cuts). That sample does not cover every possible interruption.

For the other limits, alternate the old and new crowd scenes, include all wardrobes and puppet textures in the memory check and start each region from a fresh process. Keep the raw runs with the playthrough log. Software OpenGL does not establish hardware or browser frame rates. Neither comparison establishes how quickly a person can read a warning.

```sh
tools/release/demo/build.sh linux windows
tools/release/demo/bot.sh --unhurt=yes 1
make export-linux
make export-web
python3 tools/artrender/pack.py
python3 tools/art/capture/capture.py take build/art-capture/after
python3 tools/art/capture/capture.py compare build/art-capture/before build/art-capture/after
```

The headless bot above checks the route. Use the camera in the review bundle to record the same trip. The survey deliberately holds the sky clear and hides the HUD at the landmarks. The corrections above have separate wet-weather and hideout checks.
