# Test bot

A player made of code. It presses the same input actions as a person, so it tests what people get. It needs only the contracts in `game/core/`.

| File | Does |
| --- | --- |
| `tools/bot/bot.gd` | the bot: finds its way, opens doors, uses things, aims, fights |
| `tools/bot/bot_scenario.gd` | reads and plays scenario files |
| `tools/bot/bot_facts.gd` | what a scenario can ask about the game |
| `tools/bot/performance_probe.gd` | measures frames |
| `tests/scenario/_harness/` | `ScenarioTest` and `ScenarioFileTest`, the bases of scenario tests, and `RegionStoryTest` for a story across the real regions |

A longer play, through the whole first act, is in [playthrough](playthrough.md). It sets `interrupted`, which stops a walk as soon as it returns true.

## A scenario as a file

Put `<name>.json` in `tests/scenario/<feature>/`. Beside it, one script plays every file in the folder. Its name must start with `test_`, and it has one line: `extends ScenarioFileTest`.

```json
{
  "about": "At night, the player walks around a wall and kills a husk hand to hand.",
  "sandbox": "infected/yard",
  "hour": 23.5,
  "seed": 7,
  "steps": [
    {"do": "go_to", "target": "Husk", "reach_m": 3},
    {"do": "fight", "target": "Husk", "within": 60},
    {"do": "expect", "expect": "not alive('Husk') and alive('Player')"}
  ]
}
```

Only `sandbox` and `steps` are required. `seed`, `hour` and `clock_running` replace the values of the sandbox, and `commands` are console lines to run first. Three examples are in `tests/scenario/bot/`.

### Steps

Places are `"at_m": [x, y]` in metres, or `"target"`: a node name, `Player`, or `@group` for the nearest living member of a group. `within` is a time limit in seconds, 30 if left out.

| `do` | Takes | Meaning |
| --- | --- | --- |
| `go_to` | place, `reach_m`, `within` | finds a way around walls and opens doors |
| `walk_to` | place, `reach_m`, `within` | walks in a straight line |
| `use` | `target`, `within` | goes there and interacts |
| `fight` | `target`, `within`, `skill` | fights hand to hand to the end. `skill`, from 0 to 1, is the chance to block an attack. |
| `aim_at`, `stop_aiming` | place | points the right stick |
| `press` | `action` | taps an input action |
| `hold` | `action`, `seconds` | holds it. With 0 seconds, until a `release`. |
| `release` | `action` | lets go |
| `wait` | `seconds` | |
| `wait_until` | `expect`, `within` | waits for an expression to become true |
| `expect` | `expect` | fails unless the expression is true |
| `command` | `line` | runs a console command |
| `measure` | `frames`, `median_ms` | measures frames, and fails above the limit |

### Expressions

The usual operators, `and`, `or`, `not`, and these:

| Function | Gives |
| --- | --- |
| `exists(id)`, `alive(id)`, `health(id)`, `level(id)` | about one entity |
| `meter(id, meter)` | `stamina` or `viral_load` |
| `metres_between(a, b)` | a distance |
| `count(group)` | nodes in a group |
| `events(name)` | how often an event was emitted, such as `combat.entity_died` |
| `day()`, `hour()`, `paused()` | |
| `node(id)`, `part(id, child)` | the node itself, for what a feature documents: `part('Player', 'Inventory').count_of('item.scrap') > 0` |

A failure names the step and the values: `step 3 expect alive('Player'): ... is false. alive('Player') is false`.

## A scenario as code

For anything the format cannot say, extend `ScenarioTest`. After `open_sandbox`, the bot is in `bot`:

```gdscript
await open_sandbox("infected/yard")
assert_true(await bot.go_to(Vector2(200, 0)))
assert_true(await bot.fight(husk, 40.0, 0.5))
assert_true(await bot.wait_until(func() -> bool: return lamp.lit, 5.0))
```

Methods that can fail return false instead of waiting forever. Coordinates in code are world units.

## Outside the tests

```sh
tools/bot/run.sh play  tests/scenario/bot/kill_a_husk.json     # headless, prints every step
tools/bot/run.sh watch tests/scenario/bot/kill_a_husk.json     # in a window, at normal speed
tools/bot/run.sh probe infected/crowd 300 16.6                 # frames of a sandbox, with a limit
```

`probe` renders. Without a display it uses a virtual one and the processor, so its times are then only good for comparing two versions on the same machine. `draw_calls` does not depend on the machine.

## Good to know

- `go_to` waits for navigation to settle, which takes about a tenth of a second of real time.
- It crosses doors but not height levels. Go to a link and `use` it.
- A locked door stops it, and `go_to` fails when its time is up.
- For numbers over many days, see [simulation.md](simulation.md).
- Blocking uses the random stream `bot`, so a seed always gives the same fight.
