# Playing again

New Game Plus, run codes, the numbers of a run and the record of past runs. Look at the screens with `make run ARGS="--sandbox=replay/replay"`.

## Parts

| Part | What it is |
| --- | --- |
| `ReplayService` | The step of New Game Plus, the numbers of the run being played, and the record. Saved as the section `replay`. |
| `ReplayStats` | Counts kills, things made, dens, jobs, deaths and distance |
| `ReplayRun` | One run as numbers, also the one being played (`snapshot()`) |
| `ReplayArchive` | Runs that are over, in `user://runs.save`, and the best of each way out on each difficulty |
| `ReplayCode` | A seed as text to pass on |
| `ReplayPrint` | A fingerprint of all that a seed lays out, for comparing two computers |

## New Game Plus

Whoever has escaped can start a new game with the experience and perks of one of the last five escapes, and with nothing else. Containers and first crafts teach again. The nights are harder: `content/tuning/replay.json`, `plus`, holds factors on tuning values for each step, as difficulty modes have them, and they multiply with those of the mode. Each New Game Plus from an escape on New Game Plus is one step higher. Steps after the last one in the file are like the last.

The skills are handed over as if the new run had been saved with them, so they count before the first door opens. Runs that ended before this feature have no skills on record, so they cannot be carried on.

## Run codes

`K7QF-2M9D`: 32 bits of seed, the difficulty, whether there is a deadline, and a check character. The difficulty is part of it because it changes how much there is to find. A code sets it for the new game, and the player may change it again. Any other text is a seed too, through `FlowService.seed_from_text`. **Codes have been passed on, so their format and the order of `ReplayCode.MODES` never change.**

A code gives the same ground plans, places, scenes, packs of a day, loot, locks, hearts of dens and places of key items, on every computer with the same version of the game. An update that changes the rules of a region changes what its codes lead to. Fights, visitors and traders depend on what the player does and are not the same. Keen Eye and other perks that touch `loot.abundance` add to what is found.

To keep it so, randomness has to come from `Rng.fixed` or `RegionGenerator.random_for`, and a list has to be sorted by text: two `StringName`s compare by where they lie in memory, which differs from one start of the game to the next. `tests/unit/replay/test_replay_print.gd` starts a second copy of the game and compares. New things that a seed decides belong in `ReplayPrint`.

To compare two computers by hand, use `runprint <code>` in the console of both, or:

```sh
godot --headless --path . -- --sandbox=replay/print K7QF-2M9D
escape.exe --headless -- --sandbox=replay/print K7QF-2M9D
```

## Numbers and record

The last page of a run shows its numbers, *This run* in the pause menu those so far, and *Past runs* in the main menu the last 30 runs with a table of ways out and difficulties. Only endings that `EndingRecord` counts are kept. `EndingRecord` still holds the endings, slides and mementos. A run that began before this feature says that its numbers are too low.

## Slots

- `pause_menu`: a `UiScreen` opened from the first page of the pause menu, with `params.title_key` and an optional `is_available()`.
- `run_summary`: a `Control` between the facts and the buttons of the last page.

## Tuning

`content/tuning/replay.json`: `plus` as above, `archive.runs` and `archive.offered` for how many runs are kept and offered, and `distance` for how often the player's place is looked at and what counts as being carried rather than walking.

## Debug

`runcode`, `runprint [code]` and `plus [step]`.
