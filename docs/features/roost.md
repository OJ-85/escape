# The Roost

The boss of Brennock: the alpha of a Nightjar pack, on the deck of the parking structure (`location.brennock.parking`). Try it with `make run ARGS="--sandbox=brennock/roost"`.

## The fight

- **It circles in the dark** and pounces from up to `pounce_reach_m`. A mark on the ground shows where it comes down. The mark leads a runner, and turns red when the place is fixed. Then step aside.
- **Its hide turns blows.** It takes `hide_factor` of the damage, and `open_factor` while it lies in ultraviolet light or staggers from it. In the air nothing hits it.
- **Four floodlights** stand in the corners. A green pilot light means ready. One burns for `lit_seconds`, then rests for `rest_seconds`. The alpha tears the cable when it falls, so a light is good for one daze of `daze_s`. Any other ultraviolet light works too: flares, lamps, the pole.
- **Three nests** give one yearling each at three quarters, half and a quarter of its health, `young_limit` at most. A nest that was torn down gives none. The yearlings fear ultraviolet light like every Nightjar.
- **Below half health** it pounces twice in a row.
- **Leaving** the deck for `reset_seconds` heals it and sends it back to sleep.

It sleeps until something is loud or comes within `wakes_at_m`, so the nests can be torn down first. The bar shows its health, golden while it is open. After four blows on its hide it says what is wrong.

Its death sets the story flag `brennock.roost_cleared`, kills the yearlings and leaves bloom, a UV strip and electronics.

## Tuning

`content/enemies/roost.json`, and `roost`, `roost_light` and `roost_nest` in `content/tuning/brennock.json`. The scripted tactics in `tests/scenario/brennock/roost_tactics.gd`, with the fire axe and three bandages, won 12 of 12 runs in 65 to 96 seconds. A bot that only swings dies. No person has played it yet.

## How it works

`RoostAlphaBehaviour` builds on `InfectedTypeBehaviour`, and the yearlings are Nightjars with other numbers. `RoostFight` is the `roost` marker: it knows the deck, resets the fight and remembers the end. Markers: `roost deck=34x34`, `roost_light circuit=<name>`, `roost_nest`, and a dormant `spawn enemy=enemy.roost_alpha` beside the first.

## Known gaps

- There is no ending scene and no music of its own.
- The night director still sends its waves to the streets below.
