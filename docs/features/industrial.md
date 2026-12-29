# Industrial hazards

Gas, power and cranes for maps. Dangerous to the player, and worse for whoever is lured into them. Try them with `make run ARGS="--sandbox=industrial/machine_yard"`.

## On a map

Any location can use these legend types. `line` and `circuit` are words that join things of the same map.

| Legend type | Keys | What it is |
| --- | --- | --- |
| `gas_leak` | `line`, `radius_m`: 3 if left out | Gas gathers here while the valve of its line is open |
| `gas_valve` | `line`, `open=yes` | Opens and closes every leak of its line |
| `power_switch` | `circuit`, `on=yes` | Feeds a circuit |
| `power_lamp` | `circuit`, `radius_m`, `colour` | Burns while it is fed |
| `power_spark` | `circuit` | A torn cable: sets off gas around it while it is fed |
| `power_shutter` | `circuit` | Put it in a gap of a wall. Up while it is fed. Never the only way to something needed. |
| `live_floor` | `circuit`, `size=<width>x<height>` from this cell to the right and down | Water that shocks while it is fed |
| `crane` | `line`, `circuit`, `way=<cells>x<cells>` to the right or down, `drops_s` | A load that travels overhead while it is fed. With `drops_s` it lets go by itself every so many seconds. |
| `crane_control` | `line` | Drops the load |

A valve and a leak without its partner do nothing, so every leak needs a `gas_valve` on the same map.

## Rules

- **Gas** builds up over some seconds and thins out when the valve is closed. Thick gas takes the breath of whoever has no respirator, and makes them cough. A shot, a bomb, a flare or a spark burns it all at once. One blast sets off the pockets around it. Walls protect.
- **Power** is routed, not added. A location feeds `power.capacity` circuits. One more trips them all, with a noise.
- **A crane** warns before the load lands: the shadow grows and a ring shows the reach. It falls without power, but only power lifts it again.
- **Lamps, water, shutters, sparks and cranes** can share a circuit, so light may cost safety.
- Machines do more harm to the infected than to people.

## For other features

- `IndustrialEvents.bus()` has `valve_turned`, `circuit_changed`, `grid_tripped`, `gas_burned` and `load_landed`.
- The condition `circuit_live` with `location` and `circuit`, for quests and conversations.
- `IndustrialLeak.ignite_at(tree, position, level, flame_m)` for a new kind of flame. Or add its noise to `gas.igniters` in the tuning file, with how far the flame reaches.
- Damage carries `meta.industrial`: `blast`, `load` or `shock`. A boss can read it in a health modifier.

## How it works

`IndustrialSystem`, one per world, keeps an `IndustrialPlant` for every location: its valves and wiring. So a switch works for things in a part of the map that is not loaded. It is saved as the section `industrial`. The rules are in `IndustrialPlant`, `IndustrialGasPocket` and `IndustrialCraneCycle`, which need no world. The rest are the things on the map, all built on `IndustrialThing`.

## Tuning and debug

`content/tuning/industrial.json`. All numbers are first guesses. `industrial burn` sets off the gas near the player, `industrial drop` drops the loads.

## Known gaps

- A fire that burns already does not set off gas that reaches it later.
- The infected do not avoid any of this. Paths do not know about shutters.
- The sounds are borrowed from other features.
