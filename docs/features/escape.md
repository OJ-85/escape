# Escape routes, the deadline and endings

The ways out of Calder, the board in the hideout where one is planned, the day the state burns, and what the player reads at the end. Try it with `make run ARGS="--sandbox=escape"`, and the endings alone with `--sandbox=escape/slides`.

## Parts

| Part | Does |
| --- | --- |
| `EscapeSystem` | One per world: `EscapeSystem.current(tree)`. Routes, the bag of each, survivors, and the end of the run. Saved as `escape`. |
| `CauterizeClock` | `EscapeSystem.clock`: when Operation Cauterize falls |
| `RouteDef` | A way out, from `content/routes/` |
| `EscapeBoard` | The board on a wall. On a map, `escape_board`. In a location with a hideout it works once that is claimed. |
| `EscapeBoardLayer` | Opens the screen of the board |
| `EscapeOutcome` | How the run ended, written down before the world is gone |
| `EndingResolver` | Picks the slides |
| `EndingScreen` | Shows them, then a summary, credits and unlocks, see [endings.md](endings.md). Registered as `scenes/ending`. |

## Writing a route

`content/routes/<name>/<name>.json`:

```json
{
  "id": "route.under", "name_key": "under.name", "plan_key": "under.plan", "order": 20,
  "known_when": [{"if": "flag", "flag": "under.heard"}],
  "finale": "quest.under.finale", "ending": "ending.under",
  "requirements": [
    {"id": "charges", "kind": "gear", "text_key": "under.charges", "item": "item.charge", "count": 3},
    {"id": "map", "kind": "knowledge", "text_key": "under.map", "hint_key": "under.map_hint",
     "faction": "faction.holdouts", "when": [{"if": "flag", "flag": "under.map"}]}
  ]
}
```

- **`known_when`** pins it to the board for good. `closed_when` makes it impossible for as long as it is met.
- **A requirement** is an item that the player packs at the board, or conditions from [quests.md](quests.md). Conditions are looked at all the time, so one like `viral_load` can be lost again. `kind` is `gear`, `ally`, `knowledge` or `condition`. `faction` names who can help.
- **The steps before** are ordinary quests. Start them with `"auto_start": true` and the condition `{"if": "route", "route": "route.under", "state": "chosen"}`, or in conversations.
- **The finale** is the quest of the last step. It needs `"auto_start": true`, `"repeat_after_hours": 0`, and in `requires` the condition `route` with the state `underway`. Finishing it ends the run with the route's ending, after the effects in `on_complete`. Failing it sends the player back to the board, with the gear still packed.
- Packed gear is not in the backpack. If the finale needs it there, use `give_item` in `on_start`.

The states are `hidden`, `known`, `chosen`, `ready`, `underway` and `done`, and `closed`. `Events.progress.route_changed` announces them.

## Words for quests and conversations

| Condition | Fields |
| --- | --- |
| `route` | `route`, `state` |
| `cauterize` | any of `known`, `fate` (`lands`, `delayed`, `stopped`), and `min` and `max` days left |

| Effect | Fields |
| --- | --- |
| `learn_cauterize` | the player finds out the date |
| `delay_cauterize` | `action`, `days`. Each action counts once. |
| `stop_cauterize` | |
| `save_survivor` | `npc`, `saved` (true if left out). The dead do not count. |

## The deadline

Cauterize falls at dusk of day 30, and up to 6 days later with delays. A save from before this date was set, on day 21 or later, keeps day 40 and 10 days. The player is warned only after learning the date, but in the last three days everyone knows. On the last day the radio counts down. Then the run ends with `ash`, which offers the weekly saves.

**A finale is not cut off.** While a route is under way the strike is held for up to 36 hours (`hold_hours`): the player hears that it has begun and sees it far away (`CauterizeGlow`), and it ends the run only if the route fails or the time is up.

**Too late:** the sheet of a route warns when what is missing probably takes longer than is left. Each open requirement counts as 5 hours, unless it has its own `hours`.

The open clock of [progression.md](progression.md) sets `cauterize.enabled` to 0, and then it never falls. In One Life, an ending with `resume` deletes the saves of the run, like a death.

## Writing an ending

`content/endings/<name>.json` has a `title_key`, `escaped`, and `slides`. A slide has a `text_key`, a `mood` (`dark`, `dawn`, `fire`, `ash`) and maybe an `image`, which replaces the drawn view. It is shown when everything it mentions is true:

| Field | True when |
| --- | --- |
| `carrier` | the player left with a Viral Load of 50 or more, or did not |
| `cauterize` | its fate is in the list: `lands`, `delayed`, `stopped`, or `open` in a run without a deadline |
| `survivor`, `survivors_min`, `survivors_max` | this person was saved, or this many people |
| `when` | any story conditions |

A file with `"role": "epilogue"` adds its slides after those of every ending that is an escape, in `order`. So a companion brings their own slide in a file of their own.

The endings and epilogues of the game are listed in [endings.md](endings.md).

An ending starts with the effect `ending` or `Events.progress.ending_reached`, both without the prefix `ending.`. One without a definition shows only the summary, titled `ending.<id>.title` if that text exists.

## Tuning and debug

`content/tuning/escape.json`: the date, delays, warnings, the load that makes a carrier, and the slides.

- `route` lists the routes. `route known|choose|pack|begin samples.culvert` changes one. `pack` is free.
- `cauterize [learn|stop|delay <days>|left <days>]`, where `left` moves the clock.
- `board` opens the board anywhere. `ending <id>` ends the run.

`tools/validate/check_escape.py` finds unknown rules, flags that nothing sets, and finales that cannot start or be repeated.

## Known gaps

- Items in the stash do not count when packing. Carry them.
- Slides that name no `image`, such as the sample ending, still show the shader drawn view. The pictures there are: [story_art.md](story_art.md).
