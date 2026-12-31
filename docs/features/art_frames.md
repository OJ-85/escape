# Frame playback

ArtRig reads the [baked format](art_render.md). A rig without sheets uses its puppet. While migrating one rig, keep its puppet for clips still waiting for sheets. The old calls and the runtime lookup in `def.clips` continue to work. `def.baked` holds the frame arrays. Read them only.

The legs take their phase from distance and turn with travel. A stance or moving strike can replace just the upper layers. A hold, pair or one-shot can take the whole body. The last pose crossfades over 100 ms while sockets interpolate. The contact sample waits for the wind-up to finish, including delays. Start and stop clips play at movement edges when present.

- `socket` also follows mouth, back, knees, elbows and feet. Legacy leg and pack names map to feet and back. The hand's height and forward reach set held item order.
- `react(incoming, fatal, blast)` takes the world direction the hit travels. It selects a rear or blast variant if present. `pair(other, first, second)` starts two authored halves together with the first half's duration. The caller aligns the feet and owns gameplay.
- A wardrobe variant uses the base frame layout, with a suffix on the layer, for example `sheet.rigs.husk.walk.body_coat`. Missing variants use the original layer. On web append `_web` last.
- Sheets load on first use by an actor in the active region. Godot shares resources by path and the last actor leaving releases them. No global collection pins other regions' sheets. Browser sheets use half-size rectangles with the same world pivot.

## Fixture and comparison

In a disposable checkout, run setup and [the renderer](art_render.md) first. The fixture writes a worker to the checkout for this test only. The lab loads the `art/rigs` sandbox with a comparison layer. Use a display or xvfb-run.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tests/scenario/art/render_worker.py
make import
.tools/godot/godot --fixed-fps 60 --resolution 1440x1120 res://tests/scenario/art/frame_lab.tscn
.tools/godot/godot --fixed-fps 60 --resolution 960x540 res://tests/scenario/art/frame_lab.tscn -- bench old
.tools/godot/godot --fixed-fps 60 --resolution 960x540 res://tests/scenario/art/frame_lab.tscn -- bench new
```

The shot in `build/frame_review.png` pairs old and new rows for walk, aim, light blow and death. The fixture uses an extended glove to test aiming and a forward fall to test the hold. It is development geometry.

![Puppet and frame comparison](../../tests/scenario/art/review/worker.jpg)

### ART-05 measurements

Godot 4.8, software OpenGL, 150 visible bodies. Each run warmed up for 40 frames then took 180 samples. Times below are milliseconds, measured in the order shown. Measure again on target hardware for the gate.

| Body | Median advance | Median frame | 95th percentile frame |
| --- | ---: | ---: | ---: |
| Puppet | 3.16 | 14.80 | 19.65 |
| Worker | 2.04 | 11.92 | 16.83 |
| Worker | 2.12 | 12.61 | 17.96 |
| Puppet | 3.43 | 18.50 | 24.38 |

For the five worker clips the imported texture files totalled 2,051,290 bytes at full size and 1,058,262 at half size. With four bytes per colour and normal pixel, one per shine pixel and mipmaps, the decoded estimates were 23.82 MB and 5.96 MB. Keep the renderer's lossy setting for large colour and normal images and use the smaller sheets on web. Disk compression alone saves no decoded memory. This choice controls residency. Export size also depends on which files are packed.

## Sharing a garment between looks

A rig can now supply a `looks.dyes` table. Each key is the same look name used in its wardrobe. For example, this uses the coat's geometry, lit normals and specular response at both resolutions.

```json
{"linen": {"sheet": "coat", "fabric": "#9b9993", "trim": "#d6b587", "cool": true}}
```

Set `cool` for the blue coat and denim. Leave it false for the rust jacket. The shader measures the red and blue channels before applying the creature's shade and the crossfade. It keeps neutral skin out of the cloth mask. Trim follows the original wear and stitching. The wardrobe caches one material per dyed look. No texture is copied at runtime.

The puppet keeps its own outfit unless an entry specifies `puppet`, the suffix of a garment it can borrow. Check the borrowed torso and sleeve together. Neutral fabrics take little dye. These are sample combinations in Godot, with the walk and blow above and the older puppet parts underneath. There are only two rendered body sheets per motion here.

![Garments on a shared rig](../../tests/unit/art/fixtures/cloth.jpg)
