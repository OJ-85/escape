# Components

An **entity** is a scene whose root is in the group `entity`. Its components can sit anywhere below the root. Find them from any node of the entity:

```gdscript
var health: HealthComponent = HealthComponent.of(node)   # null when it has none
var entity: Node = Components.entity_of(node)
```

Look components up in `_ready` or later. A component without an entity above it reports an error.

| Component | Base | Purpose | Key members |
| --- | --- | --- | --- |
| `LevelBody` | Node | Height level. Sets the root's collision layers and drawing order. | `level`, `category`, `collides_with`, `level_changed`, `level_of(node)`, `follow(node, callable)` |
| `HealthComponent` | Node | Health and death | `health`, `max_health`, `modifiers`, `apply_damage(info)`, `heal`, `revive`, `damaged`, `died` |
| `MeterComponent` | Node | A spendable amount: `stamina`, `viral_load` | `of(node, id)`, `value`, `maximum`, `try_spend`, `changed` |
| `Hurtbox` | Area2D | Where an entity can be hit | `team`, `limb`, `damage_multiplier`, `enabled`, `hurt` |
| `Hitbox` | Area2D | A dangerous volume | `team`, `activate(info)`, `deactivate()`, `landed` |
| `NoiseEmitter` | Node2D | Noises that characters hear | `emit_noise(&"noise.walk")`, `radius_scale` |
| `LightSensor` | Node2D | How lit the entity is. Written only by the senses feature. | `exposure`, `uv`, `exposure_changed` |
| `Interactable` | Area2D | Something to use | `prompt_key`, `hold_seconds`, `rank`, `blocks_way`, `enabled`, `condition`, `interacted` |
| `Interactor` | Area2D | Picks and uses the best interactable | `target`, `hold_progress`, `use()`, `player_controlled` |
| `Saveable` | Node | Makes its parent part of the save | [saves.md](saves.md) |

## How a hit travels

1. The attacker fills a `DamageInfo` and calls `Hitbox.activate(info)`. Keep it active for at least three physics frames.
2. The hitbox gives each enemy `Hurtbox` on its level a copy, once per activation.
3. The hurtbox applies its limb and multiplier, and passes the copy to `HealthComponent.apply_damage`.
4. Every callable in `modifiers` may change the info. Armour, blocking and perks go here.
5. Health drops, and `Events.combat.entity_damaged` and `entity_died` are emitted.

Damage without a hitbox, such as fire or falling, starts at step 3 with `HealthComponent.apply_damage`.

## What the player scene must have

The scene registered as `player` has the groups `entity` and `player`, and the components `LevelBody`, `HealthComponent`, `MeterComponent` for `stamina` and `viral_load`, `Hurtbox`, `Interactor`, `NoiseEmitter`, `LightSensor` and a `Camera2D`. Its root is a `CharacterBody2D`, and it attaches the `player` extension slot. The placeholder in `game/core/sandbox/` meets this today.

## Spawning

Add entities with `WorldRoot.current(tree).spawn(entity, position, level)`, which sets the level before the entity is ready. To move one between levels, use `change_level`.
