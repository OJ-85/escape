# Doors and searchable objects

![Three old rows followed by the new set at 32 pixels per metre](../../tools/artrender/things/workshop.jpg)

The first three rows repeat below with the same 19 objects. The single crate has no handle. Its searchable counterpart has a brass grip on the near edge. The door swivels around the pin at its left end. The narrower door and window frame are the pieces in the style test.

Below those are two rows of new parts. The first carries a padlock, a wood split, a dent, torn steel, a board, loose glass and a piece of broken timber. The second carries the safe, bin, open box, contents, drawer, cabinet door and space under the hatch. The last row shows three painted props and the player for scale.

![Dusk, point lamps and grey memory](../../tools/artrender/things/lighting.jpg)

## Rendering

[The models](../../tools/artrender/things/workshop.py) use the orthographic Cycles camera and material sheet from ART-04. The [studio](../../tools/artrender/things/studio.py) checks for clipping before cutting each canvas. Rust dulls areas of the metal pass, leaving the highly reflective glass clear. Dirt and oxidation use a stable seed from the part name. The manifest keeps the original pivots. There are 33 sets of colour, normals and shine plus a CanvasTexture for each.

From the project root, after preparing the ART-04 environment, run

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 \
    .tools/artrender/bin/python tools/artrender/things/workshop.py
make import
python3 tools/validate/check_art_render.py
```

Two consecutive renders under Blender 5.3.1 produced the same 132 hashes.
