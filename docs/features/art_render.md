# Headless frame renderer

A line worker moves economically, always keeping one hand ready. The development model tests that idea with a walk and a right-handed blow. Its pictures live in the build directory. It changes no playable rig.

## Bake

On x86-64 Linux install Python 3.13 (including venv) and a recent pip with `--python` support. The first run installs Blender's pinned Python wheel, OpenEXR, NumPy and Pillow in `.tools/artrender`. No display, GPU or Blender installation is needed. The environment is independent of game setup and CI.

```sh
tools/artrender/run.sh
tools/artrender/run.sh --only attack_light
tools/artrender/run.sh --model machine
python3 -S tools/validate/check_art_render.py build/artrender
python3 tools/artrender/test_render.py
```

The first command bakes the worker. The second replaces a single clip. The third exercises a door hinge, generator fan and turret. The fourth checks the result with only the Python standard library. The last runs opt-in tests in a temporary directory, including a complete rebuild comparison.

For an approved character, pass `--name` with its rig filename stem, `--item art_NN` for the owning manifest and `--out .` at the repository root. Keep the same manifest owner for subsequent clips on that rig. Start with an existing rig to retain the puppet parts and external contract. A new rig file is a fragment for inspection until the base fields are supplied. Run `make import validate` after installing and review the result under the game lights. Keep the hash ledger under `tools/artrender/hashes/`.

## Making a model

- Give the actor a layer list, a clip table and a pose function. Each sample places the joints of the skeleton in metres. +X is forward, +Y the actor's left, +Z up. The analytic elbow and knee solver bends toward a pole. Place skin, clothing shells, fingers, hair and equipment as volumes on these bones. The model controls which shells are visible.
- Animate the hips before the shoulders. Use keyed curves for the reach and recovery, linear travel on planted feet and a damped spring for loose gear. Pre-roll loops for two cycles so the spring approaches periodic motion. Avoid mutable state shared across clips.
- Cycles sees the layers in adjacent lanes at 128 pixels per metre. Emission supplies the base colours. The same exposure gives normal, depth, UV and object-index passes. UVs sample the eight [material studies](../art/reference/README.md#materials) in reading order from zero. The object index encodes the cell and shine. Depth and coverage supply creases and the rim. Scene lights and shadows are left to Godot.

## Reading the result

`frames` is the manifest ID of an index, such as `sheet.rigs.worker`. Append the clip and layer to address its CanvasTexture, for example `sheet.rigs.worker.walk.legs`. Append `_web` for a sheet at half resolution. The colour, normal and shine maps share UVs. Slopes and shine are half the colour dimensions.

Each entry in `clips` has name, mode, seconds, nominal fps, stride in metres, strike share (zero if absent), and matching arrays of frames and sockets. A loop omits the duplicate closing sample. A one-shot includes its last pose. Frame rectangles and offsets use full-size pixels. Each layer holds [x, y, width, height, left from pivot, top from pivot]. Divide all six numbers by two on web and double the draw scale. Trimmed cells align to four pixels with eight pixels of gutter at full size. Identical cells on a layer share storage.

A socket is [forward metres, right metres, clockwise radians, height metres]. The rig origin stays fixed when a pose changes shape. Keep handheld items separate. The validator checks the stored hashes of clips and pictures, layer IDs, map sizes, mipmaps, gutters and frame counts.

## Godot review

The pairs below show the puppet above the baked worker. Read the blow first, then the walk, eight samples per row. The development capture loaded the atlas regions by manifest ID in a separate Godot checkout. ART-05 connects these regions to ArtRig.

![Blow and walk](../../tools/artrender/worker.jpg)

The same pipeline moving a door, a generator and a turret through every sample.

![Moving prop fixtures](../../tools/artrender/props.jpg)

## Wide props

The [rigid part studio](../../tools/artrender/things/studio.py) takes the largest width or height assigned to the item in the art list and leaves four clear pixels on each side for the camera. Small props keep the original 192 pixel exposure. Each part still has to fit inside its own canvas at 128 pixels per metre.

Run the wide bed and clipped model checks from the project root after preparing the Blender environment.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/things/test_studio.py
```
