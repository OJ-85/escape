# Layers

The world has three height levels: `BELOW`, `STREET` and `ROOF`. Things on different levels never touch, because every physics category has one bit per level.

Never write a raw layer number. Use `Layers.bit(category, level)` and `Layers.mask([categories], level)`. On an entity, `LevelBody` does this for you.

## Physics categories

| Category | Blocks | Used for |
| --- | --- | --- |
| `SOLID` | movement, sight, light, projectiles | walls, closed doors |
| `LOW` | movement | fences, cars, counters. Can be vaulted. |
| `VEIL` | sight | smoke, tall crops, curtains. May be an area. |
| `GAP` | walking | roof edges, holes. Crossed by traversal moves. |
| `PLAYER`, `NPC` | - | characters |
| `PROP` | - | thrown and pushed objects, projectiles |
| `HURTBOX` | - | what a hitbox looks for |
| `INTERACTABLE` | - | what an interactor looks for |
| `ZONE` | - | areas with rules: den air, gas, safe light |

The bit is `level * 10 + category`, so 30 of the 32 bits are used and two are spare. A new category is not possible without a redesign.

## Navigation

Every level shares the default navigation map. Separate them with `Layers.nav_bit(kind, level)`: `WALK` for ground, `VAULT` for ways over low obstacles, `CLIMB` for ways between levels. An agent's navigation layers say what it can do. When it changes level, update them.

Two engine limits apply where levels overlap:

- Edges that coincide are joined, even across levels, and a third one is dropped. That breaks paths. Compiled maps shift each level by a few units to avoid it; anything else that adds walkable areas must do the same.
- A `NavigationLink2D` snaps to the nearest polygon of any level, so it cannot join two levels at one place. Cross low obstacles with a region on the `VAULT` layer. Change level by going to a `link` marker and using it.

## Light

`Layers.light_bit(level)` goes into `light_mask` on sprites, `range_item_cull_mask` and `shadow_item_cull_mask` on lights, and `occluder_light_mask` on occluders. The street uses bit 1, the engine's default. An occluder only casts a shadow from lights that have its bit in `shadow_item_cull_mask`.

## Drawing order

`LevelBody` sets the entity's `z_index` to -100, 0 or 100. Inside a level, use relative offsets from -49 to 49.

## Sight

`SightQuery.is_clear(near, from, to, level)` is the one line-of-sight test, so the player and the infected always agree.
