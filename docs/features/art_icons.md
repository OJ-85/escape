# Inventory pictures at 40 pixels

![Original slots above, replacement slots below](../../tools/artpaint/icons.jpg)

The two grids follow the ART-52 rows in the [asset list](../art/assets.csv). Both are Godot captures with the game's ItemSlot reduced to 56 pixels, leaving 40 for its TextureRect. Each picture is a separate 128 × 128 texture. The six ART-07 pictures stay in both grids. The new pictures keep the same asset IDs and centre pivots.

The clean can carries an aeroplane. The dirty one has sediment and a crooked cap. A tag hangs from the shop key, the gate key has a square bow, and the pick is bent wire. Look for a clip and thumbprint on the orders, a crooked rectangle on the stamped form, and an empty space below the lines on the blank. The laser sight has an amber beam here to keep red for damage. The crosses on the kits are green.

![Thirty inventory pictures beside the held equipment](../../tools/artpaint/held.jpg)

The hand pictures here are the current top views at 72 percent size. The first hockey stick had a second blade. The replacement keeps the black tape and single bend. The upper faces and proportions still differ from the inventory profiles, particularly the grips of firearms. ART-54 replaces the held views. The scavenger's pipe has no corresponding inventory slot.

This is a visual review in Godot. Recognition by new players has yet to be measured. Separate pictures for the items borrowing these IDs follow in ART-53.

## Making another pass

The [recipe book](../../tools/artpaint/recipes/art_52.json) records 98 paintings from the material sheet and a neighbouring icon. Nine more use the [Blender fallback](../../tools/artpaint/recipes/art_52.py). It takes a 672-pixel exposure through the ART-04 camera, bakes a light above and to the left from the normal and shine passes, and hands the result to the same importer. From the repository root with the renderer installed, run

```sh
PYTHONPATH=tools/artgen:tools/artpaint:tools/artrender .tools/artrender/bin/python tools/artpaint/recipes/art_52.py
make import validate
```

The staged demo drops the four aviation pictures and five checkpoint pictures. The remaining 98 new icons stay in its manifest.
