# Traversal

How the player gets over, up, across and down, and which infected can follow. Try it with `make run ARGS="--sandbox=traversal/roof_course"`.

## Moves

One button, `traverse`, does what fits the place. A ring on the ground shows where the player would land, and a red cross a gap that is too wide.

| Move | How | Not possible when |
| --- | --- | --- |
| vault | towards something `LOW` | it is thicker than `vault.max_depth_m`, there is no room behind it, or it is a window with its glass. Without stamina it only gets slow. |
| jump | towards a `GAP`, low walls at its edges included | it is wider than 4 m, or 5.5 m with the long jump; no stamina |
| slide | in a sprint, with nothing ahead | less than 1 m of room, no stamina |
| climb | at a ladder, pipe, staircase or hatch, also with `interact` | a hit that staggers throws the player off |
| mantle | at a `ledge`, upwards. Fast. | no stamina, or a hit that staggers |
| zipline | at the start of a cable | at its far end |
| drop | `crouch` and `traverse` at the edge of a roof | there is no street below the edge |
| roll | hold a direction while dropping | no stamina. Without the roll a drop costs `drop.damage` health. |
| grapple | `use_tool`, with `item.grapple_line` worn as the tool | no roof within 12 m of the aim, or under a roof |

Falling by accident is not possible, because a `GAP` stops walking.

## Flow

Every move adds points, a repeated one only half. Points reach three tiers. Each takes 10 % off every stamina cost and raises the Agility experience of the next moves by a quarter. Standing still or waiting too long ends it.

## Parts

| Part | Job |
| --- | --- |
| `TraversalProbe` | looks at the world and plans a move, or says why there is none. Changes nothing. |
| `TraversalMove` | one plan |
| `TraversalComponent` | carries plans out for the player. `TraversalComponent.of(player)` |
| `TraversalFlow`, `TraversalFlowMeter` | the points, and the chevrons on the display |
| `TraversalGuide` | the ring and the cross. Off with `setting.interface.prompts`. |
| `TraversalLink` | replaces `MapLink`, for all kinds of `link` |
| `TraversalSystem` | one per world: dims the street seen from a roof, and equips infected |
| `TraversalClimber` | vaulting and climbing for infected |

## For other features

- **Events:** `Events.player.traversal_performed(move)` and `flow_tier_changed(tier)`. Agility experience is announced with `Events.progress.experience_gained(&"agility", amount)`; the progression feature has to add it up.
- **Long jump:** set `TraversalComponent.of(player).has_long_jump`. Whoever unlocks it saves it.
- **During a move** the player has no control and walls do not count. `is_moving()` and the signals `started`, `finished` and `refused` tell.
- **Infected:** the tag `vaults` in a definition takes a type over obstacles one cell thick. Every type follows prey up and down stairs, but for those with a tag in `infected.stay_on_level`. `climbs` adds ladders, pipes, ledges and hatches, slowly: half way it hangs on the edge above, and any damage then throws it back down, hurt and stunned. Types that cannot climb wait below for `infected.gather_seconds`. Nobody jumps gaps, a way up counts only when the prey can be reached from its end, and closed or smashed windows are not on their paths.
- **Maps:** see `link`, `anchor` and `vault` in [map_blueprints.md](../contracts/map_blueprints.md).

A game saved in the middle of a jump puts the player on the nearest firm ground when it is loaded.

## Tuning

`content/tuning/traversal.json`. Names carry their units. `swell` is how much the figure grows at the top of a move, which is how height reads from above. `view.street_from_roof` is the colour factor on the street below. Noises are in `content/noise/traversal.json`.

The poses and sounds are borrowed from combat and footsteps until there are proper ones.

## Debug

`longjump` toggles the long jump, `flow [points]` shows or adds Flow, `give item.grapple_line` and `equip item.grapple_line` hand out the line.
