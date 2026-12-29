# Night visits

Seventeen night events on top of the ones the night director came with. The director plans them like any other (see `director.md`): they cost points of the night's budget, belong to days and regions, and two nights in a row never bring the same one.

The data is in `content/night_events/night_visits.json`. Each script in `game/night_visits/` serves several events, so most new ones need no code.

| Script | What happens | Events |
| --- | --- | --- |
| `night_guest.gd` | Somebody knocks at the hideout. The player speaks with them through the door, boarded or not | `bitten_neighbour`, `crate_until_dawn`, `choir_guest`, `night_inspection` |
| `night_sounds.gd` | Something is heard and not seen. It may lure the infected away, hold waves back, or call some | `distant_gunfight`, `church_bell`, `dead_calm`, `on_the_roof`, `car_alarm` |
| `night_delivery.gd` | Things are left outside under a light, at the door or in the street | `supply_drop`, `lantern_left` |
| `night_march.gd` | People come through, for the hideout or on their way past it | `scavenger_raid`, `lost_patrol`, `choir_walk` |
| `night_tenant.gd` | An infected comes home, knocks, and carries something | `old_tenant` |
| `night_radio.gd` | A voice that is not meant for the player, each heard once in a run | `radio_voices` |
| `night_stall.gd` | The generator stops until somebody starts it again | `generator_stalls` |

The parameters are described at the top of each script.

## A new guest at the door

1. Add a person to `content/npcs/` and a conversation with `"when": [{"if": "night_guest", "event": "night_event.<name>"}]`.
2. Let every ending apply `{"do": "night_guest_leaves"}`. `{"do": "night_guest_draws"}` sends the event's `enemies` to the hideout.
3. Add the event with `night_guest.gd` and `needs_home`.

Nobody has to answer. A guest knocks as often as `knocks` says and leaves. A guest who cannot reach the door gives up after `patience_seconds`.

## Rules

- Nothing here outlasts the night except what was given: items stay where they lie.
- People of a march are not saved. When the time is up, those out of sight vanish and the others run.
- `tests/unit/night_visits/` simulates 40 runs and checks that every visit occurs and that the nights stay inside the director's bands. `tests/scenario/night_visits/` runs each of them at a hideout and takes every answer.
