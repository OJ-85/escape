# Millrace proof for ART-07

**Olli approved the look, movement and 30-clip first release on 2026-12-31.** The baseline is beae174. This is a staged encounter rendered by Godot, with the same positions, lights, camera and strike times on each checkout. The camera moves closer for each exchange. The sequence uses scripted movement. Combat AI and the rules of play are unchanged.

## Reproduce the comparison

Use the [renderer](art_render.md) with the models player and husk, the output directory set to the project root and the item art_07. The wardrobe variant shares its layer bounds with the first outfit. Both deaths tip the skeleton and turn the head as the cheek reaches the road. The player keeps the outside cable loop and a free hand. The Husk reaches first and drags the legs after it.

The [painting recipes](../../tools/artpaint/recipes/art_07.json) cover three Millrace surfaces, seven props, six icons and Ines Calloway. A transparent portrait may use a margin to place its silhouette inside the dialogue canvas. It still needs at least double resolution at the fitted size.

Copy the proof scene and script to the baseline checkout too. After importing each checkout use a display or xvfb-run. Run with a writable build folder.

```sh
.tools/godot/godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 24 --resolution 1280x720 res://game/art/sandbox/proof.tscn -- record
ffmpeg -f rawvideo -pix_fmt rgb24 -s 1280x720 -r 24 -i build/proof.rgb -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart build/proof.mp4
```

The recording is 720 frames. Use stills for one picture per second, items for the six icons and portrait, sheets for the full atlas load, or sheets half for the browser textures. Run bench at 960×540 for the 150-body comparison. The [motion tool](art_motion.md) gives individual films and measurements.

## Observations

An explicit outfit without a rendered body sheet keeps its own puppet until a sheet is available. This covers NPCs sharing the player skeleton and disguises. Taking the outfit off restores the rendered player.

- All 14 clips met the sampled rate, wrap and reach checks. Planted-foot drift peaked at 0.1 mm. The light attack reached its peak 2.5 ms early and the Husk 8 ms late.
- 63 of 84 possible directed cuts exceed 6 cm before blending. This includes impossible cuts such as standing up directly from a final death pose. A 100 ms eased transition blends the layers and sockets. Sampling 12 joints at changes of upper or lower clip in the scripted fight gave a largest first-frame displacement of 3.42 cm across 60 changes at 24 Hz, and 0.27 cm across 57 changes at 60 Hz. These measurements cover the first frame of the transition. A swinging hand moves farther during the blow.
- The six reference paintings produced 12 sheets. The street uses five paintings from ART-03 and twelve fresh ones. Total so far is 23 generated images, all used. The tool exposes no plan percentage, remaining allowance or per-image charge. No paid API was used. Of 769 rows in painted items, 17 have paintings here. One accepted image per remaining row would require 752 more before retries, subject to changes in scope.

## Measurements

Godot 4.8, Linux, four processor threads, Mesa software OpenGL. The observations describe this machine. Browser texture memory is measured with the half-size resources on the same renderer. No hardware GPU, Steam Deck or live browser timing is claimed.

| Measure | Baseline | Proof |
| --- | ---: | ---: |
| Linux game pack | 91.73 MB | 104.55 MB |
| Browser startup files excluding deferred music | 57.65 MB | 70.03 MB |
| Millrace new game to first drawn frame | 4.29 s | 4.22 s |
| Millrace texture allocation at that frame | 148.99 MB | 159.53 MB |
| Crowd median frame times in two runs | 15.80 / 17.46 ms | 17.16 / 13.90 ms |
| Crowd 95th percentiles | 23.91 / 24.72 ms | 30.89 / 19.70 ms |

Each crowd run drew 150 walking actors, warmed up for 40 frames and then sampled 180. Order was baseline, proof, proof, baseline. The mean of the medians improved from 16.63 to 15.53 ms. One run had a slower tail. A fixed number of visible actors indexes only the layers it is drawing, so multiplying frame time by the clip count would be misleading. Repeat on target hardware. Millrace used the benchmark's new-game path with seed 1 and a separate save directory. A single run per build cannot establish a speedup.

## Capacity

There are 356 photographed poses and 49 layer sheets per resolution. Reading all sheets into the engine took 0.518 s for full size and 0.122 s for half size. Texture allocation increased by 92.85 and 23.19 MB respectively. The current pack ships both resolutions to both targets.

Run `python3 tools/artrender/pack.py` after a fresh web export to see the clips still missing from the release cut and the change in browser download. It rejects unplanned clips and changes in duration, mode or frame count. The full backlog remains visible through `tools/art/status.py`.

The [approved cut](../art/proof_scope.csv) counts 12 samples per second for idle and 24 otherwise, rounding up and including the last pose for non-loops. It keeps the 14 proof clips first, then prioritises the player's and Husk's missing movements. Figures below scale the measured texture cost by frame count. Download projections use the entire proof delta per frame, including a proportional allowance for painting and metadata. Body size, wardrobe complexity, deduplication and the mix of paintings could change the result.

| Scope | Poses | All full / half textures | Added Linux / browser download | Full / half sheet load |
| --- | ---: | ---: | ---: | ---: |
| 14 measured | 356 | 92.9 / 23.2 MB | 12.8 / 12.4 MB | 0.52 / 0.12 s |
| 30 approved | 671 | 175 / 44 MB | 24 / 23 MB | 0.98 / 0.23 s |
| 106 with a later expansion | 3,286 | 857 / 214 MB | 118 / 114 MB | 4.78 / 1.13 s |
| 572 at current density | 18,897 | 4,929 / 1,231 MB | 680 / 657 MB | 27.5 / 6.48 s |

This is a stress case for loading everything together. The game loads sheets on demand. The 106-clip expansion needs a separate desktop pack and a limit on how many frames stay resident. The current budgets cannot carry all 572 at this density. See the [approved limits](../art/animation.md#limits). Keep the original inventory to track the deferred clips.

## Review frames

![Before and after under the same torch](../../tools/artrender/review/millrace.jpg)

[Player film strips](../../tools/artrender/review/player.jpg) · [Husk film strips](../../tools/artrender/review/husk.jpg)
