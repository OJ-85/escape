# Where grounds meet

![Same strip in Godot before and after](../../tools/artpaint/joins.jpg)

The same 35 by 16 metre strip at seed 31, from water on the left through soil, grass, gravel, asphalt and slabs to a wooden floor. The upper view uses ART-30. Below it, silt breaks up the waterline and tufts creep over the path. On the right, one side of the road collects water while the other has chips of concrete. Wet areas use the gutter painting and normal map. They have no effect on traction.

## Choosing a cut

For a tile with matching borders, append `_b` and optionally `_c` to the asset ID. All versions need the same size, lighting maps and pivot. A regional replacement has its own set of variants. It never inherits a mismatched rim from a shared tile.

* In a location, MapTiles builds one vertical atlas for each material with variants. The same offset applies to colour, normal and shine. A square keeps its cut across chunk boundaries, including at negative coordinates. The headless server skips the atlas upload.
* In the open, RegionGroundLook associates each cell code with a starting layer, a count and a surface kind. It keeps the original cell codes for roads even when earlier materials have multiple cuts. Each patch chooses from those layers after rotating natural ground. The choice follows the seed and the square in texture space. Neither path draws from a gameplay random stream.
* The four [paintings](../../tools/artpaint/recipes/art_31.json) at the end of the arrays supply the edge colour and relief. The width varies with the paint and a larger field of wear. The region shader follows the road distances for drawn roads and the two strongest neighbours elsewhere. It leaves floors visible underneath, marking their thresholds only from the outside. The region overlay only runs where a region is built. Standalone location scenes use the tile atlas.

## Timing

I opened Millrace through the benchmark's new game path, timing the call to open the region through the first frame drawn with a player. These are seconds at 960 × 540 with Godot 4.8, software OpenGL, a fresh process for each sample and 60 fixed steps per second.

| Build | Six launches | Median | Texture allocation |
| --- | --- | --- | --- |
| ART-30, 01443ee | 4.545, 4.001, 4.166, 4.308, 3.930, 3.919 | 4.083 s | 161.30 MB |
| ART-31 | 3.901, 3.734, 3.922, 4.367, 4.025, 4.190 | 3.973 s | 194.16 MB |

In the first separate five-run trials, the median rose from 3.403 to 3.904 seconds. I changed the loader to read the pictures once for the arrays and the cut sheets, reuse imported mipmaps and keep the shine strip in one channel. To account for variation on the host I interleaved the final runs in groups of four, old-new-new-old, then new-old-old-new, then old-new-new-old. This meets the 0.30 second limit here. The difference is smaller than the spread of the measurements.

Drawing the whole seven-surface strip shown above was more expensive. Over 49 frames after 10 warmup frames per run at 1120 × 512, the medians of four run means each were 21.27 ms before and 23.74 ms after on software OpenGL. The world streaming test recorded 12.9 ms against its 20 ms threshold. That test measures work on the CPU while crossing chunks. Neither result predicts frame times on a real graphics card. The web export loaded 366 locations and starts with 18.36 MB more than the pre-proof build.
