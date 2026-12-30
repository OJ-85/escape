# Hideout

A building the player claims, boards up, powers and sleeps in. Try it with `make run ARGS="--sandbox=hideout"`. The kit is in the backpack.

## Parts

| Part | What it is |
| --- | --- |
| `HideoutSystem` | One per world. Remembers every hideout, runs power and Heat wherever the player is, and lets ultraviolet light burn the infected. Saved as the section `hideouts`. |
| `HideoutState` | Claimed or not, Heat, and the generator (`power`) of one hideout |
| `HideoutPower` | Fuel, loads and power cuts, in in-game minutes |
| `HideoutArea` | The building around a `hideout` marker |
| `Hideout` | The board that claims it. The node stands in the middle of the building. |
| `HideoutBarricade` | The place for boards at every door and window that leads outside |
| `HideoutBed`, `HideoutGenerator`, `HideoutStash` | Placed by the map |
| `HideoutLamp`, `HideoutTrap` | Set up by the player from items, and defined in `content/hideout/` |
| `HideoutPanel` | Heat, load and fuel, shown at home |

## On a map

| Legend type | Keys |
| --- | --- |
| `hideout` | `size=<width>x<height>`: the inside of the building in cells, inner walls included. `offset=<x>x<y>`: how far the marker is from its top left corner, `0x0` if left out. The marker is where the board hangs. |
| `rest` | the bed, two cells wide with the marker in the middle. It also works in a location without a hideout, and then needs no claim. |
| `generator`, `stash` | belong to the hideout of their location. They block the way, but the walkable area does not know it, so put them in corners. |

A location has one hideout at most. Its ID is `hideout.<region>.<name>`. Doors and windows in the outer wall get a barricade by themselves. Give a home 4 to 6 windows, because from day 4 infected climb through those without boards.

## Rules

- **Claiming** needs no infected inside and every outer door shut or boarded.
- **Boards** cost wood. They take only a share of each kind of damage, and the door behind them takes none. The action does what is useful: build, repair below 75% if the player has wood, or take down. New boards can only be nailed up from inside the building, so a closed door seen from the street is simply opened.
- **Power:** a can fills 5 litres. Fuel use is an idle rate plus the load. The generator refuses more than it can carry, and its noise draws the infected.
- **Ceiling lamps:** a `light` of the map inside the building burns only while the generator runs, and draws a little power.
- **UV lamps** burn the infected and drive them off for a moment. So does every other light with `uv`. An enemy with the tag `avoids_uv` only takes the damage, because its own behaviour keeps away.
- **Damage:** when the player dies at home at night, one lamp breaks or one trap is sprung. Two scrap mend a lamp.
- **Traps** are set off only by the infected. Nail board, jaw trap and fire trap need material after use; the shock plate needs a running generator with 120 W to spare, and uses fuel only when it goes off.
- **Heat** rises with noises louder than a walk, kills and lit lamps within 25 metres, and cools slowly. It stands still at night and drops at dawn.
- **Sleep** runs until dusk or morning, one hour at a time, heals 12% of health for each hour, and saves at the end. It is refused during a siege, while hunted, and while an infected is awake within 6 metres. The same things wake the sleeper, without a save.
- **Rest by day.** Somebody hurt who lies down by day gets up as soon as they are well, with the rest of the day left. The prompt says so.
- **Sleep never skips an attack.** The clock stops at the minute of every wave and event the night has planned. A wave wakes the sleeper while it is still on its way, 16 to 25 metres out, and nobody falls asleep again until it is beaten. Hours slept before that still count. Lying down is enough to make the bed the place to wake after a death. `sleep.at_night` set to 0 forbids sleep from dusk to dawn.

## For other features

```gdscript
var system: HideoutSystem = HideoutSystem.current(get_tree())
var home: HideoutState = system.home_at(point, level, margin_m)   # claimed ones only, or null
home.power.connect_load(&"workbench", 300.0)                      # false when it is too much
home.power.feeds(&"workbench")                                    # whether it has power now
home.power.disconnect_load(&"workbench")
```

- **Night director:** claimed hideouts are in the group `night_home`, with `night_home_id()`, `night_home_radius_m()` and `night_entrances()`. The director emits `siege_started` and `siege_ended`; this feature only listens. A `power_cut` event of the domain `director` stops the generator.
- **Death and respawn:** `system.last_slept` and `system.last_bed`. When the player wakes at home after a death, infected that got in and are awake are gone.
- **Crafting and loot:** the items are `item.uv_lamp`, `item.trap_spikes`, `item.trap_jaws`, `item.trap_shock` and `item.trap_fire`. They are in the `loot.common` tables, see [loot.md](loot.md).
- **A new trap** is an entry in `content/hideout/`, an item with the effect `place_<name>`, and that effect in the `item_effects` slot.

## Tuning

`content/tuning/hideout.json`: `claim`, `barricade`, `generator`, `lamp`, `uv`, `place`, `sleep` and `heat`. `home_margin_m` is how far the yard reaches around the building. The numbers of a trap are in its definition.

With the present numbers, one player who only mends boards holds three husks through night 1 for about six wood.

## Debug

`hideout [claim|board|fuel <litres>|on|off]`, `heat <0-100>` and `fit <fitting>`, such as `fit trap_jaws`. Sandboxes: `hideout` and `hideout/hideout_night`. `HideoutSandbox.besiege(count)` stands in for the night director.

## Known gaps

- Hatches and ladders from the roof cannot be boarded.
- Paths do not avoid boards. The night director chooses the entrance.
