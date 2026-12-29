# Example feature

A lamp the player can switch. It exists to show the whole pattern, and will be removed before release.

| What it shows | Where |
| --- | --- |
| A content kind with a schema and typed definition | `content/examples/`, `example_beacon_def.gd` |
| An entity built from components | `example_beacon.tscn` |
| Tuning values | `content/tuning/example_feature.json` |
| Text keys | `content/text/example_feature.csv` |
| A noise of its own | `content/noise/example_feature.json` |
| An event domain of its own | `example_events.gd`, `content/extensions/event_domains/example_feature.json` |
| A console command | `example_commands.gd`, `content/extensions/debug_commands/example_feature.json` |
| Saving | `save_state` and `load_state` in `example_beacon.gd`, and the `Saveable` node |
| An asset by ID | `assets/manifest/example_feature.json` |
| A sandbox | `game/example_feature/sandbox/beacons.tscn` |
| Unit, scenario and golden tests | `tests/*/example_feature/` |

## How it works

The player's `Interactor` finds the lamp's `Interactable` and calls it. The lamp switches, makes a noise and announces it on its own event domain. No more than `max_lit` lamps can burn at once; trying another shows a toast.

## Tuning

| Value | Meaning |
| --- | --- |
| `light_energy` | brightness of the light |
| `max_lit` | how many lamps can be lit |

## Debug

`beacons` switches every lamp.
