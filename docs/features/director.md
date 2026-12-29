# Night director

Decides what a night brings: how many infected, when and from where, and which events. It is created with every run through the `play_systems` slot. Sandboxes stay quiet unless they contain `game/director/night_director.tscn`.

| File | Does |
| --- | --- |
| `night_conditions.gd` | day, region, Heat and Viral Load, and the budget that follows |
| `night_plan.gd` | spends the budget on waves and events at nightfall. Plain data, no nodes. |
| `night_director.gd` | runs the plan: waves, events, clearing up at dawn, saving |
| `night_entry.gd` | finds places to come from |
| `night_siege.gd` | gives orders: search for the player, or break into the hideout |
| `night_event.gd` | base of all events |

## A night

1. **Budget.** `(first_night + per_day x days) x region x Heat x Viral Load`, up to a maximum. A Husk costs 1 point.
2. **Events** take up to `events.budget_share` of it. An event does not come two nights in a row.
3. **Waves** share the rest and grow towards morning. What one wave cannot spend goes to the next.
4. **Entry points** are at least 16 metres away, out of sight, not indoors, and not behind a distant closed door. The doors of the home that the player is in never count, however far away they are. Exits of the map and dark places are preferred.
5. **Orders.** Idle infected walk to roughly where the player is. If the player is in a hideout they go to its weakest entrance and beat on it. As soon as one sees the player, its own behaviour takes over.
6. **Dawn** ends everything. The infected that were sent vanish once the player cannot see it.

The same seed and conditions give the same plan. Sleep stops at each wave and event (`minutes_to_next`, `is_attacking`), so none is slept through. A wave that finds no way in for 45 minutes is dropped.

## Adding an enemy to the nights

Add `content/night_spawns/<feature>.json`:

```json
[{"id": "night_spawn.brute", "enemy": "enemy.brute", "cost": 8, "weight": 1, "min_day": 14,
  "regions": ["stacks"], "elsewhere_from_day": 22, "max_per_wave": 2}]
```

`regions` are the region part of location IDs. Empty means everywhere.

## Adding an event

Add `content/night_events/<feature>.json` and a script that extends `NightEvent`: `begin` starts it, or returns false to be tried again later; `tick` runs it; `finish` cleans up. Call `end` when it is over. `director.spawn(...)` and `director.send(...)` bring infected that belong to the night.

| Event | What happens |
| --- | --- |
| `power_cut` | Map lamps flicker and go out for a while |
| `drift_passes` | A Drift of 20 to 60 crosses the area close to the player |
| `roof_hunters` | Two to four Nightjars land on a roof nearby and hunt the player |
| `heavy_at_the_door` | A door breaker comes for the hideout. `params.enemies` is a list of preference: the first type that exists is sent, so the Brute takes over once it is in the game. |
| `knock` | Somebody knocks at a hideout door. A survivor says something new each time and leaves a gift when let in. The other voice repeats one line, and opening the door brings infected. |

## The Drift

`enemy.drift` is one body of a horde of 20 to 60 in `game/infected/types/drift/`. Spawn as many as you like: each joins the nearest `DriftHorde` with room or starts one, also after loading a save.

- All of them follow one `DriftField`, a flow field of 96 by 96 metres worked out a few cells per frame. It reads the compiled map, so it also knows chunks that are not loaded.
- Those in front slow down and those behind hurry, which keeps the horde together.
- When one is certain of the player, all of them come. A loud noise lures the horde away once nobody sees the player.
- `horde.route` holds places to visit in turn. Without one it wanders.

## Windows

From day `windows.from_day` on, a share of the common infected (`windows.share`) does not wait at the doors of a hideout. They take the bare window nearest to the player, `windows.at_once` at a time and one at each. `NightIntruder` leads one there, breaks the glass and climbs in. No path leads through a window, so it moves the body itself and holds `has_hands_full` meanwhile. Boards stop it at any moment, and any damage throws it back out. A home offers its bare windows with `night_windows()`. The mast of Channel 9 does not.

## The Nightjar

`enemy.nightjar` hunts in packs of up to four, in `game/infected/types/nightjar/`.

- **Climbing.** `NightjarClimbMap` works out from the compiled map where a wall can be climbed and which roofs are within a leap. It takes about 45 ms for the largest sandbox map, so the director does it at nightfall. Outside maps a Nightjar only walks. It does not carry the tag `climbs`, because that would add the slower climbing of the traversal feature.
- **Pack.** What one of them sees all of them know. They wait around the prey and strike one at a time (`strikers`). They feel prey on another level within `feel_m`.
- **Alone** it does not stand and trade blows. Once hit by hand it slips `slip_m` away to the darkest side for about `slip_seconds`, and strikes from there. A pack covers for the one that was hit, so its members stay.
- **Its hide** turns light blows by hand (`weak_blow`, `strong_blow`, `weak_blow_share`), except in ultraviolet light. Only a shove stops it while it crouches, and nothing while it leaps. It cannot be taken down from behind.
- **Ultraviolet light** above `uv_fear`, on itself, ahead of it or on its prey, ends the hunt for `afraid_seconds`. The pack keeps `flee_m` away. The light itself does no damage here; that belongs to the lamp.

An enemy with the tag `own_orders` gets no orders from the director and does not count as an attacker of the hideout.

## Hideouts

A claimed hideout is a `Node2D` in the group `night_home`. These methods are optional:

| Method | Default |
| --- | --- |
| `night_home_id() -> StringName` | the node's name |
| `night_home_radius_m() -> float` | `home.radius_m` |
| `night_entrances() -> Array[Node2D]` | the map doors within the radius |
| `night_home_rect() -> Rect2`, the inside of the building | the circle of the radius |

Those who get in beat on every shut door on their way to the player, or to the first entrance while that still holds.

An entrance is a solid entity with a `HealthComponent`. Its health is its strength; 0 health or an open door means anybody can walk in. The director emits `Events.hideout.siege_started` and `siege_ended`, and reads Heat from `heat_changed`.

## Roofs

`NightRoofWatch` counts how long the player stays in one place on a roof. After `roof.known_after_s` those of the night who can climb come up. After `roof.hunter_after_s` a hunter comes for the player alone, by day as listed in `roof.hunters`, and another every `roof.again_after_s`.

`NightMapGrid` of a region's ground holds the roofs and links of all places on it, so Nightjars know their way everywhere. It takes about 0.3 seconds, while the region loads.

## Events

`Events.domain(&"director") as DirectorEvents`: `night_planned`, `wave_released`, `infected_sent`, `event_started`, `event_ended`, and `power_cut(at, radius_m, seconds)`, on which generators should stop.

## Tuning

`content/tuning/director.json`. `bands` are the limits that the tests hold 100 simulated nights to, by day.

## Debug

- `director` shows the conditions, the budget and the plan. `director start`, `wave`, `event <name>` and `end` steer it.
- `overlay director` shows the same live.
- Sandboxes: `director/town`, a few minutes before nightfall, `director/drift` and `director/nightjars`.
