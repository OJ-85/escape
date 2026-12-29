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

## Licence ledger

Every licensed or commissioned file, and every addon, needs a row in `assets/ledger/<feature>.csv` with the columns `path,name,author,source,licence`. A row for a folder covers its contents.
