# Game flow

Moves the game between menu, loading, play, death and ending, and decides when a run is saved. `Services.other(&"flow") as FlowService`.

```text
boot -> main_menu -> loading -> play -> ending -> main_menu
                        ^        |
                        +- death +
```

## What to call

| Call | Effect |
| --- | --- |
| `new_game(slot, run_seed)` | starts a run and replaces the one in the slot. Without a seed, a random one. |
| `FlowService.seed_from_text(text)` | the seed for something the player typed |
| `load_save(id)` | opens any save. If it cannot be opened, nothing changes and `load_failed(text_key)` is emitted. |
| `continue_game()`, `can_continue()` | the newest save of all runs |
| `load_newest()` | the newest save of the run being played |
| `open_menu()`, `quit_game()` | autosave first |

Pausing is not here: use `GameFlow.change_to`. An ending starts with `Events.progress.ending_reached`.

## Replacing a screen

The screens are entries of the `scenes` slot. The defaults are plain and have order 0, so register yours with order 10.

| ID | Notes |
| --- | --- |
| `main_menu` | |
| `loading` | listens to `loading_progressed`. `close()` is called when the game is ready, and it then frees itself. |
| `play` | inherit `game/flow/play.tscn`, see below |
| `death` | added to the play scene, with the game paused, a moment after `Events.player.died`. Emitting `respawned` before that prevents it. |
| `ending` | `ending_setup(ending_id)` is called before it enters the tree |

`PlayScene` is the world with its player and display. Entities placed directly under its root move into the world. To build a world in code, override `prepare(report)`, which is awaited behind the loading screen. Report progress from 0 to 1, and call `super(report)` at the end to spawn the player. Nothing in the scene processes until it is done.

## Saving

| Moment | Save |
| --- | --- |
| dawn, dusk, `open_menu`, `quit_game`, closing the window | autosave |
| `Events.hideout.slept` | the slot's own save |
| the first dawn of every week | keepsake |

Nothing is saved while the player is dead or outside a run, such as in a sandbox. Saves wait until the end of the frame, so everyone has reacted to the event first.

## Settings

`FlowSettings` resets unusable values at start, writes changes to disk one second after the last one, and applies `setting.video.window_mode`, `vsync`, `frame_limit` and `resolution`. A resolution of 1080 draws at most 1080 lines and stretches them, which only helps on a larger screen. Tests and sandboxes do not start it.

## Tuning

`content/tuning/flow.json`

| Value | Meaning |
| --- | --- |
| `autosave.at_phase` | the phases of the day that autosave |
| `keepsake.every_days`, `keepsake.keep` | how often, and how many stay |
| `settings.save_delay_seconds` | wait after the last change |
| `death.screen_delay_seconds` | from death to the death screen |
| `loading.fade_seconds`, `loading.advice_count` | advice has the text keys `flow.advice.1` and up |

## Debug

`newgame [slot] [seed]`, `saves`, `autosave`, `menu` and `ending <id>`. `--smoke-test` skips the menu and starts a run. The default screens are in the sandbox `flow/screens`.
