# Saves

Writes runs to `user://saves`. The contract for features is [saves.md](../contracts/saves.md); this page covers the files, the slots and changes of format. Try it with `make run ARGS="--sandbox=saves"` and the `save` and `load` commands.

## Slots

A run lives in one of three slots, `SaveFiles.RUN_SLOTS`. Each slot can hold several saves:

| ID | Kind | Written |
| --- | --- | --- |
| `slot_1` | manual | when the player sleeps |
| `slot_1.auto` | autosave | every few minutes, after a success, at dawn and dusk, and when leaving to the menu or quitting |
| `slot_1.keep_0008` | keepsake | every seventh day, and never overwritten by a later day |

[flow.md](flow.md) decides when. `Services.save as SaveFiles` offers:

| Call | Result |
| --- | --- |
| `saves_of(slot)` | `SaveInfo` for every save of a run, newest first |
| `latest()` | what "continue" opens, or null |
| `problem_with(id)` | why a save cannot be loaded: missing, damaged or from a newer game |
| `delete_run(slot)` | |
| `save_over_frames(id)` | like `save_game`, spread over three frames so that play does not stop; `ERR_SKIP` when something newer happened meanwhile |
| `recovered` signal | an older copy was loaded because the newest was damaged |

## Files

A save is two lines of JSON. The header has a SHA-256 checksum of the content and the facts a menu shows, so listing saves does not parse them.

1. The new save is written to `.save.new` and read back.
2. The old `.save` becomes `.save.bak`, unless it is damaged.
3. `.save.new` becomes `.save`.

Reading takes the first intact file of `.save`, `.save.new` and `.save.bak`, so a crash at any step costs at most the save being written.

## When your saved state changes shape

Prefer `state.get("new_field", default)` in `load_state`. When that is not enough, add a migration:

1. Write a script with `func migrate(data: Dictionary) -> void`. It changes `data["sections"]` or `data["records"]` in place.
2. Register it in `content/extensions/save_migrations/<feature>.json` with an ID that will never change, such as `quests.split_stages`.

Every save lists the migrations it already has. On loading, the missing ones run in `order`. There is no shared version number to collide over. A save that lists an unknown migration comes from a newer game and is refused, not damaged.

`tests/scenario/saves/test_old_save.gd` opens a real run that an older version saved. When it fails, saves that people have would break: add a migration, never renew the fixture. A service that gets a new section also needs a line in `game/saves/save_blank_sections.gd`, or an older save inherits what the service knows from the run before.

## Loading order

- A system whose section is registered after `load_game` gets its state at the moment it registers. World systems can therefore register in `_ready`, but must be able to load by then.
- State of a system that no longer exists is kept in the save.
- After building a world on top of a loaded save, call `respawn_missing(world)` once. It creates dropped items and everything else with a `respawn_scene`. `PlayScene` does it.
- Free the old world before `reset()`, because a world stores its state as it goes.

- The player is created several frames after the world systems. A system that continues something with the player in it, such as `RiverRun`, has to wait until there is one.
- A player who was saved where no map is wakes beside the bed instead (`RegionPlay`).

## Tests

`tests/scenario/set_pieces/test_quit_and_continue.gd` quits to the menu in the middle of every trip, siege, den and boss fight, and continues. Add a test there for anything that goes on for a while. `load_state(save_state())` on a running world is no replacement: there the player already exists, which hid a save that ended runs.

`test_round_trip.gd` finds every scene with a `Saveable`, puts it in random states, and compares it before and after a save. New features are covered as soon as their scene exists. If yours needs a property set before it is placed, such as a definition ID, add it to `PLACED_WITH`. `fixtures/version_1.save` is a real file in the first format and must keep loading.
