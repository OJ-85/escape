# Doors and searchable objects

![Three old rows followed by the new set at 32 pixels per metre](../../tools/artrender/things/workshop.jpg)

The first three rows repeat below with the same 19 objects. The single crate has no handle. Its searchable counterpart has a brass grip on the near edge. The door swivels around the pin at its left end. The narrower door and window frame are the pieces in the style test.

Below those are two rows of new parts. The first carries a padlock, a wood split, a dent, torn steel, a board, loose glass and a piece of broken timber. The second carries the safe, bin, open box, contents, drawer, cabinet door and space under the hatch. The last row shows three painted props and the player for scale.

![Dusk, point lamps and grey memory](../../tools/artrender/things/lighting.jpg)

## Rendering

[The models](../../tools/artrender/things/workshop.py) use the orthographic Cycles camera and material sheet from ART-04. The [studio](../../tools/artrender/things/studio.py) checks for clipping before cutting each canvas. Rust dulls areas of the metal pass, leaving the highly reflective glass clear. Dirt and oxidation use a stable seed from the part name. The manifest keeps the original pivots. There are 35 sets of colour, normals and shine plus a CanvasTexture for each.

From the project root, after preparing the ART-04 environment, run

```sh
PYTHONPATH=tools/artgen:tools/artrender OPENBLAS_NUM_THREADS=1 \
    .tools/artrender/bin/python tools/artrender/things/workshop.py
make import
python3 tools/validate/check_art_render.py
```

Two consecutive renders under Blender 5.3.1 produced the same 140 hashes.

## Doors, glass and boards

![Door swings, wood, steel, glass, boards, opposite impact](../../tools/artrender/things/thresholds.jpg)

Each column advances four ticks at 60 Hz. From the project root, run the [review scene](../../tools/artrender/things/review.gd) in Godot with `--fixed-fps 60 --resolution 180x840 res://tools/artrender/things/review.tscn`. The unscaled strip goes to `build/thresholds.png`.

1. Unlock, swing past the stop and settle. The handle is brass. A padlock spans the centre of a locked door.
2. Four equal hits on wood. Each quarter of health lost adds a split. The fourth strike throws fragments downwards.
3. The same sequence from the right against an upright steel door. Named keys identify metal doors because the map format has no material field. Dents replace splits. The existing steel parry sound adds a short ring. It never emits a second noise for enemies.
4. Loose glass flies out and settles around the foot of the frame. The opening and four fragments persist after loading. Flying fragments are transient.
5. The three planks go up in sequence. They break at two thirds, one third and zero health. Repair replaces missing planks. The review drives the same board visuals directly at those thresholds.
6. A single fatal blow from below sends splinters the opposite way to row two.

The shape and occluder still respond at the original state change, even while the door is turning. A second use reverses the swing from the current angle. A hit can shake the leaf independently. Loading a save restores the settled pose from the original health, lock and open flags. No new save fields are needed.

## Storage and climbing

![Crate, shelf, locker, fridge, safe, bin, hatch and ladder](../../tools/artrender/things/storage.jpg)

The [storage review](../../tools/artrender/things/storage_review.gd) uses `--fixed-fps 60 --resolution 180x1080 res://tools/artrender/things/storage_review.tscn`. Run it to write `build/storage.png`. Read left to right at 50 ms intervals. The first six rows demonstrate every container shape with and without a lock, opening with something inside and then emptied. The review exercises the visuals independently of which loot tables can roll a lock. Two extra parts are visible here, the steel lining under the door of the safe and the round inside of the bin.

A padlock means a lockpick is needed on a map container. The brass grip identifies the movable part. While a search is pending, the cover stays closed. After a successful search the drawer, door or lid stays open. Taking the last item removes the visible bundle and putting something back restores it. The same bundle indicates any nonempty inventory. It doesn't predict particular loot. When the game offers another search at night the object closes again. The animation can finish while the inventory has paused play. On reload, storage and locks go straight to their saved state.

The final two rows show the hatch swinging on its left pin and the ladder moving under alternating loads. The traversal component supplies the climb fraction, including when the player starts on the same cell. A hit releases the ladder or drops the cover. Arrival on the far side plays the settling motion there. The level transfer still belongs to the original traversal code. Stairs stay rigid.
