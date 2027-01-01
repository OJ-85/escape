# Installing a painting

Keep the original and the input recipe outside Git. Start with the [reference book](../art/reference/README.md) and an accepted neighbour. Remove only the old decorator for the replacement ID and run `make art`. An ID still in another manifest is rejected. For example, save this as `/tmp/mailbox.json`, with the actual prompt and date of your painting.

```json
{
  "id": "sprite.world.mailbox",
  "kind": "prop",
  "tool": "Codex image generation",
  "date": "2026-12-31",
  "references": ["docs/art/reference/street.jpg", "docs/style/sheets/props_street.png"],
  "prompt": "One weathered steel mailbox directly overhead, on transparency, no lettering.",
  "allow": [],
  "margin": 6,
  "lift": 12,
  "grain": 8,
  "shine": 0.65
}
```

```sh
tools/artpaint/run.sh put art_33 /tmp/mailbox.png /tmp/mailbox.json
```

This fits the painting to the size and pivot in [assets.csv](../art/assets.csv), writes the manifest, images, import settings and recipe with output hashes, and runs `make import validate`. Use `--defer` for all but the last command in a batch. Commit the generated files, including Godot's updated import sidecars. Keep the recipe under `tools/artpaint/recipes/`. To redo one, pass its object from the recipe array with the source painting. A new generation can vary even with the same prompt.

## Recipe choices

- All kinds require at least twice the destination resolution at the fitted scale. Optional `crop` is [left, top, right, bottom] in source pixels with exclusive right and bottom edges.
- A `prop` uses real alpha or a flat RGB `key` such as [0,255,0]. A median filter cleans specks and `cutoff` rejects faint coverage below 12 by default. The fit keeps aspect ratio. Set `margin` in output pixels and optionally `offset` to the top left of the fitted subject, for example to align a post with its off-centre pivot.
- For `ground`, the centre crop fills the tile. A broad blur removes lighting gradients. The outer fifth blends into a half-tile offset on each axis. The slopes also wrap.
- Both lit kinds get a CanvasTexture with half-resolution normal and shine maps. `lift` sets the bevel height, `grain` the local relief, `shine` the strength from 0 to 1. Props receive the same rim and contact shadow as the old sprites.
- An `icon` fits inside transparent margins. A `portrait` or `picture` fills its rectangle. All three keep the painted lighting and colours. The cutout check applies to props and icons. A full bleed picture may cover every pixel. Setting an explicit margin on a portrait fits a transparent bust inside the frame and checks resolution against that fit.
- Lit RGB values end within 44 units of the nearest allowed palette entry in 8-bit Euclidean distance. For all kinds, reserve bone (within 4 of #d6cfba), saturated damage reds and UV violet. List only the meanings present in `allow` using `bone`, `damage` and `uv`. Check isolated highlights before deciding that a reserved colour is intentional.
- Import with mipmaps. Colour and normal PNGs over 100,000 bytes request lossy storage at 0.86 and 0.96 respectively. Shine and icons stay lossless. Verify imported size when reviewing a batch.

## Review

`tools/artpaint/run.sh test` exercises temporary fixtures. `python3 tools/validate/check_art_paint.py` checks the committed files without the source paintings. Both run in `make validate`. Also inspect a repeating surface and move a light around a replacement in Godot.

![Original and painted props under four lamp positions](../../tools/artpaint/lamp.jpg)

For ART-03 the same Godot scene ran in two checkouts. The upper row shows the old assets and the lower row shows trial replacements under the same five IDs. The lamp moves from right to bottom to left to top. Compare the bright edge of the dumpster and the highlight over the joint between two asphalt tiles. The icon in the foreground stays unlit. These test replacements stay outside the playable game pending the proof.

## Joining variations of one ground

For two 512 px tiles in a 1536 by 1024 painting, give the first recipe `"crop": [0, 0, 1024, 1024]`. In the second use `"crop": [512, 0, 1536, 1024]` and `"edge_crop": [0, 0, 1024, 1024]`. The edge crop uses the same resolution and opacity checks. A 34 pixel band protects the samples used for slope and crevice filters. The following 42 pixels blend into the other area of paint. This works independently of install order. Keep the same grain, shine and colour settings on both recipes.

Optional `tone` sets the mean RGB in 8-bit values before the relief pass. With a tone, `contrast` scales the differences from that mean. Use these to match the value of the previous terrain under characters. Leave both out for the original colours.

![Thirty by seventeen metres in Godot, old at top left and three trial crops at top right, then two lamp positions](../../tools/artpaint/shared.jpg)

The trial used three horizontal cuts at x = 0, 256 and 512. The 512 px colour and 256 px normal and shine maps agree exactly with the corresponding borders of the first crop. The second painting omits the long cracks that gave away a repeated patch even with seamless edges.

## Large roofs

Use one of these options on a prop after choosing the crop. Coordinates are pixels in that crop. Keep a little transparent room around the painting. The importer cleans the alpha, repeats the paint at full source resolution and then fits the result. Lighting maps are calculated across the finished joins.

- `"panel": [440, 1334, 3]` repeats the strip from x = 440 up to but excluding 1334 three times in total. Both ends appear once. Pick a pair of similar seams on a ribbed roof.
- `"sector": [83, 555, 9]` places nine copies around (83, 555) at 40 degree intervals. Paint the wedge slightly wider so that its edges overlap, then inspect the hub and the rim.

Counts range from 2 to 32. The two samples per final pixel rule still applies. These options work for structures with repeating parts. If the surface needs distinct details throughout, use a larger source.

![Old roofs on the left and painted trial on the right, with the player for scale](../../tools/artpaint/panels.jpg)

In this Godot trial the school bus repeats the strip [491, 1053) three times. The railway carriage and water tank use the examples above. The broad ring around the tank has a step at each join where one handrail overlaps the next.

## Painted scenery in the browser

The ART-34 web build reached 23.64 MB above the ART-07 baseline. The [web scenery tool](../../tools/artpaint/web_scenery.py) removes the highest resolution from the colour, normal and shine maps referenced by painted CanvasTextures. It keeps the original logical dimensions, including the odd widths in Millrace, and reuses the remaining compressed mip levels. Desktop imports, portraits, icons and animation sheets keep their existing settings.

Run `python3 tools/artpaint/web_scenery.py build/web/index.pck` once on a fresh Web export before the pack check and compression. The tool reads Godot 4.8 WebP textures. It checks the header, level count and WebP record boundaries before replacing the pack. If the engine changes format, recheck the layout and compare the two exports in Godot before updating the tool. A second pass on an already reduced pack fails.

At e346a4d8, a comparison of the exported packs after the music split found 483 changed textures among 11,027 entries. The compressed download fell by 12,999,698 bytes. All 366 locations passed the pack check. Godot loaded every affected texture with the original logical size and half the stored dimensions, rounded down. The portrait kept its original resolution.

![Full and reduced web packs at normal zoom](../../tools/artpaint/web_scale.jpg)

These views come from the web packs running in Godot with software OpenGL. The day, dusk, point light and memory captures at 32 pixels per metre matched pixel for pixel. At triple zoom, the reduced pack softens the floor grain and blanket stitching. In the full daylight capture at triple zoom the root mean square difference was 1.41% of the channel range. The images here are crops of those comparisons. These measurements do not cover browser loading time or hardware differences.

![Full and reduced web packs at triple zoom](../../tools/artpaint/web_close.jpg)

## Tintable particles

![Godot comparison on asphalt of chips, drops, smoke and sparks](../../tools/artpaint/masks.jpg)

The upper pair of rows shows the previous masks and the lower pair shows the ART-41 trial, each enlarged and small. Both use the same Godot tints. Use kind `particle` for `sprite.fx.particle_*` only. It follows the transparent cutout path and preserves soft edges without a baked outline, floor shadow, normal map or shine. Keep the pointed tail at the top for particles which aim along local Y.
