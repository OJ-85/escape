# Assets

Code and data name art and sound by ID. Files can then be replaced without touching code.

```gdscript
add_child(Assets.sprite(&"sprite.items.bandage"))        # world scale, pivot applied
texture_rect.texture = Assets.texture(&"icon.items.bandage")
Services.audio.play_at(&"sfx.combat.hit_blunt", position, level)
```

`Assets.ids("sprite.stacks.")` lists the IDs of a group, to load it before it is seen.

An ID without a file gives a coloured checker, and a missing sound gives silence. The IDs are collected in `Assets.missing` and counted by the `content` console command. Never wait for art.

## Manifest

`assets/manifest/<feature>.json` is an array of entries:

```json
{"id": "sprite.items.bandage", "type": "sprite", "path": "assets/generated/items/bandage.png",
 "size": [128, 128], "pivot": [64, 64], "origin": "generated", "licence": "project"}
```

| Field | Meaning |
| --- | --- |
| `type` | `sprite`, `tile`, `normal`, `sfx`, `music`, `font`, `shader` or `other` |
| `path` | below `assets/generated/`, `assets/licensed/` or `assets/commissioned/`, matching `origin` |
| `size`, `pivot` | in pixels, required for sprites. A replacement keeps both. |
| `licence` | `project` for our own work, otherwise the SPDX name |

Art is drawn at 128 pixels per metre and shown at a quarter of that size. Characters and weapons point right.

`tools/validate/check_assets.py` fails when an entry has no file or a file has no entry.

## Replacing generated art

| Contents | Final files | Manifest |
| --- | --- | --- |
| Paintings fitted by `tools/artpaint/` | `assets/generated/painted/` | `assets/manifest/painted_<item>.json` |
| Sheets rendered by `tools/artrender/` | `assets/generated/rendered/` | `assets/manifest/rendered_<item>.json` |

Use a lower-case item name such as `art_33`. Each ID has one owner. Keep its size and pivot from [the inventory](../art/assets.csv), with `origin` set to `generated` and `licence` to `project`. Give each colour, normal and shine file its own manifest entry when the public ID points to a CanvasTexture.

Move the ID in one pull request.

1. Find the decorator in `tools/artgen/artgen/generators/`. Remove just the decorator for that ID. A sprite and its icon may share a function. Check for aliases in other manifests, including the regional wall, floor and roof tiles. Give aliases their own files before retiring the shared path.
2. Run `make art`. It regenerates the original manifest and contact sheet and removes the obsolete files. Its byte check still covers every remaining old asset.
3. Install the replacement with the same public ID. For paintings follow [the recipe instructions](../features/art_paint.md). Record the final hashes and commit the recipe or rendering script with the generated files. Keep uncut paintings out of Git.
4. Run `make import` and `make validate` if the installer deferred them. Commit the import sidecars with the manifest. Check the result in the running game under a moving light before updating any affected golden screenshots.

## Licence ledger

Every licensed or commissioned file, and every addon, needs a row in `assets/ledger/<feature>.csv` with the columns `path,name,author,source,licence`. A row for a folder covers its contents.
