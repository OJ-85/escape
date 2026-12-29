# Sandboxes

Every feature has at least one sandbox in `game/<feature>/sandbox/`: a small scene that shows it working on its own. Scenario tests and golden screenshots use them too.

Inherit `res://game/core/sandbox/sandbox.tscn`. It gives a floor, a `WorldRoot`, the player, the display and a fresh save, seed and clock. Entities placed directly under the root are moved into the world on their level. In a text scene:

```text
[ext_resource type="PackedScene" path="res://game/core/sandbox/sandbox.tscn" id="1"]
[node name="MySandbox" instance=ExtResource("1")]
start_hour = 23.0
```

| Property | Default |
| --- | --- |
| `spawn_player`, `player_position`, `player_level` | true, centre, street |
| `show_hud` | true |
| `start_hour`, `clock_running` | 12, false |
| `run_seed` | 1 |

`wall.tscn` in the same folder is a plain wall with a `size`, for quick rooms.

Open one with `make run ARGS="--sandbox=player"`, or with `sandbox player` in the console. The name is `feature` or `feature/scene`.

## Scenario tests

Extend `ScenarioTest`, which opens a sandbox and plays it through input actions:

```gdscript
extends ScenarioTest

func test_player_switches_the_lamp() -> void:
	await open_sandbox("example_feature")
	assert_true(await walk_to(Vector2(60, 0)))
	await press(&"interact")
```

`hold(action, seconds)` and `seconds(amount)` are also there. A11 extends this harness.
