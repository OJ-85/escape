# Runtime systems

Autoloads, in start order: `Localization`, `Assets`, `Extensions`, `Events`, `Content`, `Rng`, `Settings`, `GameFlow`, `GameClock`, `Services`, `Debug`. New autoloads are not needed: use a `world_systems` node or a service.

## GameClock

The only source of time of day. One real second is one in-game minute, so a day lasts 24 real minutes. It runs only in the `PLAYING` state.

| Phase | Hours |
| --- | --- |
| dawn | 06 to 07 |
| day | 07 to 21 |
| dusk | 21 to 23 |
| night | 23 to 06 |

- A day starts at dawn, so night 3 follows day 3 even after midnight.
- Read `day()`, `hour()`, `phase()`, `phase_progress()` and `is_night()`. Measure durations with `total_minutes()`.
- `advance(minutes)` and `advance_to_hour(hour)` emit everything passed on the way, in order. `set_time(day, hour)` jumps silently.
- Listen to `Events.world.phase_changed`, `hour_passed` and `day_started`.

## Rng

All randomness that affects play comes from the run seed.

- `Rng.stream(&"loot")` is a running generator. Its position is saved. Use one stream per system.
- `Rng.fixed(&"loot", container_id)` depends only on the seed and the names. Use it for anything created on demand, so the order in which the player finds things does not matter.
- Cosmetic randomness, such as particle spread, may use the global functions. Golden scenes may not.

## GameFlow

States are `BOOT`, `MENU`, `LOADING`, `PLAYING`, `PAUSED` and `ENDING`. `change_to(state)` refuses moves that make no sense and emits `Events.app.flow_changed`. It owns `SceneTree.paused`, so nothing else sets it. `force(state)` is for sandboxes and tests.

To start, load or leave a run, call `Services.other(&"flow") as FlowService`, which moves the state and the scenes together: see [the flow feature](../features/flow.md). Features change the state themselves only to pause and resume.

## Settings

Player preferences, kept apart from saves. Define them in `content/settings/<feature>.json`; the settings screens are built from the definitions. Read with `Settings.number(id)`, `is_on(id)` or `value(id)`, and react to `Events.app.setting_changed`.
