# Extensions

Features plug into shared places by adding `content/extensions/<slot>/<feature>.json`. Nobody edits another feature's scene.

```json
{"entries": [
  {"id": "stamina_bar", "scene": "res://game/player/ui/stamina_bar.tscn", "order": 20, "params": {}}
]}
```

An entry has a `scene` or a `script`. Entries are created in `order`, then by ID. If the new instance has `extension_setup(params: Dictionary)`, it is called before the instance enters the tree.

| Slot | Created by | An entry is |
| --- | --- | --- |
| `player` | the player scene, as its children | a node, usually with its own components |
| `hud` | the display shell, in a `CanvasLayer` | a `Control` that places itself with anchors |
| `world_systems` | `WorldRoot`, when a world opens | a node that lives as long as the world |
| `play_systems` | `PlayScene`, when a run is played, and not in sandboxes | a node that lives as long as the run is open |
| `workbench_panels` | the workbench screen | a `Control`. `params.title_key` names its tab. |
| `pause_tabs` | the pause menu | a `Control`. `params.title_key` names its tab. |
| `debug_overlays` | the `overlay` command, on first use | a `Control` |
| `debug_commands` | the console, at start | a script that calls `Debug.register` in `_init` |
| `event_domains` | `Events.domain(id)` | a `RefCounted` with signals |
| `map_markers` | `MapChunk`, at each map marker whose type is the entry's ID | a `Node2D`. `map_setup(marker)` is called first. The highest order wins. |
| `services` | `Services` | a node, see below |
| `scenes` | whoever needs that scene | a scene, see below |
| `save_migrations` | the save service, when it loads an older save | a script with `migrate(data)`, see [saves.md](saves.md) |

Use a slot with `Extensions.attach(slot, host)`, `Extensions.entries(slot)` or `Extensions.pick(slot, id)`. To offer a slot of your own, declare it in `content/extensions/_slots/<feature>.json`: `{"slots": ["name"]}`.

## Replacing a default

In `services` and `scenes`, several entries can share an ID and the highest `order` wins. Core defaults have order 0, so a feature registers its own with order 10. Core files are never edited.

| Slot | ID | Default | Replaced by |
| --- | --- | --- | --- |
| `services` | `save` | `SaveService`, in memory | A9 |
| `services` | `flow` | `FlowService`, reached with `other` | nobody |
| `services` | `audio` | `AudioService`, silent | A8 |
| `services` | `platform` | `PlatformService`, no store | E5 |
| `scenes` | `player` | placeholder actor | A1 |
| `scenes` | `hud` | none, the sandbox attaches the `hud` slot itself | A7, a `CanvasLayer` that attaches the slot |
| `scenes` | `main` | the sandbox room, the first scene after start | A9, which opens `main_menu` |
| `scenes` | `main_menu`, `loading`, `play`, `death`, `ending` | plain screens and a plain room from [the flow feature](../features/flow.md) | A7, B11, B14. `play` is the [first playable map](../features/first_playable.md) until the region replaces it with a higher order. |

A replacement service extends the default class and overrides its methods. Reach services with `Services.save`, `Services.audio` and `Services.platform`. `Services.platform` knows the store and the device: `is_handheld()`, `gamepad_name(joy)`, `open_keyboard(field)` and `user_id()` have safe answers without a store. A feature can add a service under a new ID and reach it with `Services.other(&"id")`. All services start with the game, before the first scene, so one that only listens to events misses nothing.
