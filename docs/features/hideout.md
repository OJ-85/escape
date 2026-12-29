# Hideout

A building the player claims, boards up and sleeps in. The generator, lamps, traps and stash follow in a second part. Try it with `make run ARGS="--sandbox=hideout"`. The kit is in the backpack.

## Parts

| Part | What it is |
| --- | --- |
| `HideoutSystem` | One per world. Remembers every hideout, runs power and Heat wherever the player is. Saved as the section `hideouts`. |
| `HideoutState` | Claimed or not, Heat, and the generator (`power`) of one hideout |
| `HideoutPower` | Fuel, loads and power cuts, in in-game minutes |
| `HideoutArea` | The building around a `hideout` marker |
| `Hideout` | The board that claims it. The node stands in the middle of the building. |
| `HideoutBarricade` | The place for boards at every door and window that leads outside |
| `HideoutBed` | Placed by the map |
| `HideoutCover` | On the player: strikes do not reach through boards |

## On a map

| Legend type | Keys |
| --- | --- |
| `hideout` | `size=<width>x<height>`: the inside of the building in cells, inner walls included. `offset=<x>x<y>`: how far the marker is from its top left corner, `0x0` if left out. The marker is where the board hangs. |
| `rest` | the bed, two cells wide with the marker in the middle. It also works in a location without a hideout, and then needs no claim. |

A location has one hideout at most. Its ID is `hideout.<region>.<name>`. Doors and windows in the outer wall get a barricade by themselves.

## Rules

- **Claiming** needs no infected inside and every outer door shut or boarded.
- **Boards** cost wood. They take only a share of each kind of damage, and the door behind them takes none. The action does what is useful: build, repair below 75%, or take down. Stand a little to the side of the middle of a door to reach the boards instead of the door.
- **Heat** rises with noises louder than a walk and kills within 25 metres, and cools slowly. It stands still at night and drops at dawn.
- **Sleep** runs until dusk or morning, one hour at a time, and saves at the end. It is refused during a siege, while hunted, and while an infected is awake within 6 metres. The same things wake the sleeper, without a save.

## For other features

```gdscript
var system: HideoutSystem = HideoutSystem.current(get_tree())
var home: HideoutState = system.home_at(point, level, margin_m)   # claimed ones only, or null
home.power.connect_load(&"workbench", 300.0)                      # false when it is too much
home.power.feeds(&"workbench")                                    # whether it has power now
home.power.disconnect_load(&"workbench")
```

- **Night director:** claimed hideouts are in the group `night_home`, with `night_home_id()`, `night_home_radius_m()` and `night_entrances()`. The director emits `siege_started` and `siege_ended`; this feature only listens. A `power_cut` event of the domain `director` stops the generator.
- **Death and respawn:** `system.last_slept` and `system.last_bed`.

## Tuning

`content/tuning/hideout.json`: `claim`, `barricade`, `generator`, `sleep` and `heat`. `home_margin_m` is how far the yard reaches around the building.

With the present numbers, one player who only mends boards holds three husks through night 1 for about six wood.

## Debug

`hideout [claim|board|fuel <litres>|on|off]` and `heat <0-100>`. `HideoutSandbox.besiege(count)` stands in for the night director.

## Known gaps

- Hatches and ladders from the roof cannot be boarded.
- Paths do not avoid boards. The night director chooses the entrance.
- Outside boards, the strikes of infected still reach through walls and closed doors.
