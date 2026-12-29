# Events

`Events` holds one signal bus per domain. Use it when the sender should not know who listens. Within one entity, use the component's own signals instead.

```gdscript
Events.combat.entity_died.connect(_on_entity_died)
Events.ui.toast_requested.emit(&"items.full", {"item": "Rope"})
```

Rules:

- A signal reports something that happened (`entity_died`) or asks for something (`toast_requested`). Requests end in `_requested`.
- An entity in a payload is the entity root, never one of its components. It may be freed soon after, so do not keep it.
- Listeners must not depend on the order in which they are called.

## Adding signals

Core domains are frozen. For signals of your own feature, add a domain:

1. Write `game/<feature>/<feature>_events.gd`, a `RefCounted` class with signals, like the core ones.
2. Register it in `content/extensions/event_domains/<feature>.json`:
   `{"entries": [{"id": "<feature>", "script": "res://game/<feature>/<feature>_events.gd"}]}`
3. Use it with `(Events.domain(&"<feature>") as MyEvents).my_signal`.

## Core domains

### Events.app

Application state. Emitted by GameFlow and Settings.

| Signal | Payload | Note |
| --- | --- | --- |
| `flow_changed` | `from: StringName, to: StringName` | The game state machine moved. Names are in GameFlow.STATE_NAMES. |
| `setting_changed` | `id: StringName, value: Variant` | A player setting has a new value. |
| `new_game_started` | `run_seed: int` |  |

### Events.world

Time of day and the playable world.

| Signal | Payload | Note |
| --- | --- | --- |
| `phase_changed` | `from: StringName, to: StringName` | Phases are &"dawn", &"day", &"dusk" and &"night". |
| `hour_passed` | `day: int, hour: int` |  |
| `day_started` | `day: int` | A new day begins at dawn, so a night belongs to the day before it. |
| `world_ready` | `world: WorldRoot` |  |
| `entity_level_changed` | `entity: Node, from: Layers.Level, to: Layers.Level` |  |
| `location_entered` | `location_id: StringName` |  |
| `door_changed` | `door: Node, is_open: bool` |  |

### Events.combat

Damage and death of any entity.

| Signal | Payload | Note |
| --- | --- | --- |
| `attack_started` | `attacker: Node, kind: StringName` |  |
| `entity_damaged` | `entity: Node, info: DamageInfo` | After modifiers, with the amount really lost. |
| `entity_healed` | `entity: Node, amount: float` |  |
| `entity_died` | `entity: Node, info: DamageInfo` | Emitted once per death, before the entity is removed. |
| `wound_changed` | `entity: Node, wound: StringName, active: bool` | Such as &"bleeding" or &"fracture". |

### Events.player

The player character.

| Signal | Payload | Note |
| --- | --- | --- |
| `spawned` | `player: Node2D` |  |
| `died` | `info: DamageInfo` |  |
| `respawned` | `player: Node2D` |  |
| `traversal_performed` | `move: StringName` | Such as &"vault" or &"climb". |
| `flow_tier_changed` | `tier: int` | Traversal Flow, 0 to 3. |

### Events.senses

What can be seen and heard.

| Signal | Payload | Note |
| --- | --- | --- |
| `noise_emitted` | `noise: NoiseEvent` | Emit through NoiseEmitter, not directly. |
| `player_noticed` | `by: Node` | A character became aware of the player. |
| `player_lost` | `by: Node` |  |

### Events.items

Inventory and equipment.

| Signal | Payload | Note |
| --- | --- | --- |
| `picked_up` | `entity: Node, stack: ItemStack` |  |
| `dropped` | `entity: Node, stack: ItemStack` |  |
| `used` | `entity: Node, stack: ItemStack` |  |
| `equipped` | `entity: Node, slot: StringName, stack: ItemStack` | The stack is null when the slot was emptied. |
| `container_opened` | `entity: Node, container: Node` |  |
| `crafted` | `entity: Node, stack: ItemStack` |  |

### Events.hideout

The player's hideouts and the night siege.

| Signal | Payload | Note |
| --- | --- | --- |
| `claimed` | `hideout_id: StringName` |  |
| `heat_changed` | `hideout_id: StringName, heat: float` | 0 to 100. |
| `power_changed` | `hideout_id: StringName, powered: bool` |  |
| `slept` | `hideout_id: StringName, hours: float` |  |
| `siege_started` | `hideout_id: StringName` |  |
| `siege_ended` | `hideout_id: StringName` |  |

### Events.progress

Quests, factions, experience, Viral Load and escape routes.

| Signal | Payload | Note |
| --- | --- | --- |
| `quest_changed` | `quest_id: StringName, state: StringName` |  |
| `objective_changed` | `quest_id: StringName, objective_id: StringName` |  |
| `reputation_changed` | `faction_id: StringName, value: int` | -100 to 100. |
| `experience_gained` | `tree: StringName, amount: float` |  |
| `skill_level_reached` | `tree: StringName, level: int` |  |
| `viral_load_changed` | `value: float` | 0 to 100. |
| `viral_state_changed` | `from: StringName, to: StringName` |  |
| `route_changed` | `route_id: StringName, state: StringName` |  |
| `ending_reached` | `ending_id: StringName` |  |

### Events.ui

Requests to the interface. Anyone may emit them.

| Signal | Payload | Note |
| --- | --- | --- |
| `toast_requested` | `text_key: StringName, params: Dictionary` |  |
| `subtitle_requested` | `speaker_key: StringName, text_key: StringName, seconds: float` |  |
| `interact_target_changed` | `target: Interactable` | The player's current target, or null. |
| `screen_opened` | `screen: StringName` |  |
| `screen_closed` | `screen: StringName` |  |

### Events.fx

Requests for visual effects. Anyone may emit them.

| Signal | Payload | Note |
| --- | --- | --- |
| `effect_requested` | `id: StringName, at: Vector2, level: Layers.Level, params: Dictionary` |  |
| `shake_requested` | `strength: float, seconds: float` | Strength from 0 to 1. |
| `hit_stop_requested` | `seconds: float` |  |
| `kick_requested` | `direction: Vector2, strength: float` | Pushes the view once in a direction. Strength from 0 to 1. |
