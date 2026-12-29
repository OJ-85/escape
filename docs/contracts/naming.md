# Naming and units

| Thing | Rule | Example |
| --- | --- | --- |
| Content ID | `<domain>.<name>`, lower case, digits and `_`, more dots allowed | `item.pipe_wrench` |
| Asset ID | `<type>.<feature>.<name>` | `sprite.infected.husk_torso`, `sfx.combat.hit_blunt` |
| Save ID | `<region>.<location>.<thing>`, or `Saveable.make_id()` for things made in play | `millrace.school.locker_3` |
| Text key | `<feature>.<name>` | `hideout.bed.too_noisy` |
| Files and folders | snake_case | `night_director.gd` |
| `class_name` | PascalCase, with the feature in front unless it is clearly unique | `HideoutGenerator` |
| Signals | past tense for events, `_requested` for requests | `door_changed`, `toast_requested` |

IDs are `StringName` in code: `&"item.pipe_wrench"`. Never rename an ID once it has shipped in a save.

## Units

Data files and documents use metres, seconds, in-game minutes and hours. Name the unit in the field: `speed_mps`, `radius_m`, `hold_seconds`. Scenes use world units, 32 to a metre. Convert with `Units.m()` and `Units.to_metres()`.

Rotation 0 faces right (+X), so art for characters and weapons points right.

## Groups

Constants are in `Groups`. A feature's own groups start with its name.

| Group | Members |
| --- | --- |
| `entity` | The root of everything that has components |
| `player` | The player, exactly one while playing |
| `infected`, `human` | Characters of that kind |
| `saveable`, `light_sensor` | Added by the component of that name |
| `light_source` | `PointLight2D` nodes that light the world and count for exposure |
| `world_root` | The world in play. Use `WorldRoot.current(tree)`. |

## Teams

A team is a `StringName` on hitboxes, hurtboxes and noises: `player`, `infected`, `holdouts`, `ferrymen`, `fca`, `choir`, `scavengers`. Empty means no side. Same-team hits are ignored unless `friendly_fire` is set.
