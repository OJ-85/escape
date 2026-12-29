# Style guide

What Escape looks like and how its art is made. `make art` draws every picture again from code in `tools/artgen/`; [sheets/](sheets/) shows them all, one picture for each generator file. The reference pictures are in `tests/golden/art/`, and the scene behind them is `art/style_test`.

- [rigs.md](rigs.md): characters and how they move
- [Art feature page](../features/art.md): effects, screen looks, debug commands

## The look

1. **Light tells the story.** A picture must read when only one lamp is on. Draw things at the brightness they have at noon, and leave darkness to the lights.
2. **Muted, dirty, worn.** Nothing is new. Colours come from `palette.py`, then get grain, grime and rust.
3. **Three colours are reserved.** Bone white is infection. Red is blood and damage. Violet is ultraviolet light, which means safety. Never use them for anything else.
4. **The player is the only warm ochre figure.** Helmet and jacket can be found at a glance in any light.
5. **Shapes before detail.** At normal zoom a person is about 45 pixels wide on a 1080p screen. A Husk is wide and reaches forward, a Sprinter is narrow with its arms trailing behind. A new creature needs an outline of its own.
6. **Dark outline, soft contact shadow.** Both come from `Canvas.finish`. Sunlight and shadows are never painted in, because the lights move.

## Rules for every picture

| Rule | Value |
| --- | --- |
| Scale | 128 pixels per metre, shown at a quarter |
| Direction | characters, weapons and vehicles point right |
| Ground textures | 4 by 4 metres, repeat without a seam |
| Sizes | even numbers of pixels |
| Seen from | straight above, no perspective |

A lit asset is a `CanvasTexture` (`.tres`) that joins up to three images: colour (`.png`), slopes (`_n.png`) and shine (`_s.png`). The last two are half size. Because `Assets.texture(id)` returns the joined one, features get relief and shine without doing anything.

To replace generated art with painted art, keep the size and pivot, and point the manifest entry at the new file.

## Using it

- **Ground:** a `tile.world.*` texture covers 16 cells of 1 metre. As a tile set atlas, choose the cell by `position mod 4` and the pattern continues.
- **Download size:** a picture whose imported file is over 100 KB is stored lossy: `compress/mode=1` in its `.import`, quality 0.86, and 0.96 for the `_n` relief, which turns blocky below that. It takes a fifth of the space and looks the same in play. Leave `_s` pictures and icons as they are.
- **Lights:** `sprite.fx.light_round` and `sprite.fx.light_cone` are shapes for `PointLight2D`. Give lights a `height` of about 110. Lower ones leave flat ground dark, because it is lit at a grazing angle.
- **Overhead things** such as `lamp_post` and `tree_dead` go at a relative `z_index` of 45, above characters.
- **Walls** are the cut top of a wall. Make the shadow shape a little thinner than the wall, so that light catches its edge.

## Adding a picture

Add a function to a file in `tools/artgen/artgen/generators/`, or add a file there. Files are found by scanning.

```python
@sprite("world.crate", 128, 128)
def crate(c):
    c.paint(box(c.x, c.y, 0, 0, 104, 104, 3), p.WOOD, lift=14, bevel=4, grain=0.3)
    c.grime(0.4)
    c.finish(shadow=0.7)
```

- `@icon("items.crate", turn=-45, zoom=1.2)` on the same function makes an inventory picture of 128 by 128 pixels, turned, scaled and with light painted in.
- Medical things carry a green or white cross. A red cross on white and a white cross on red are emblems protected by law, and games are not allowed to use them.
- The ID becomes `sprite.world.crate`. Several decorators on one function draw variants with different options.
- `lift` is the height in pixels and `bevel` the width of the rounded edge. Together they make the relief.
- `tools/artgen/run.sh --only crate` draws just that one. Finish with `make art`, `make import`, and look at its sheet.
- Commit the pictures and their `.import` files. Each file in `generators/` has its own manifest and sheet, so put new things in a new file and branches do not conflict. If a merge still does, take either side and run `make art`. Never edit `assets/manifest/art_*.json` or anything in `assets/generated/sprites/` by hand.

`make validate` draws everything again and fails if a single byte differs. To keep that true on every machine, do not use `np.sin`, `np.power` with fractions, `np.dot` or the clock. `shapes.turned` is the way to rotate.
