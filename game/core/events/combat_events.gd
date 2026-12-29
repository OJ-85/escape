class_name CombatEvents
extends RefCounted
## Damage and death of any entity.

@warning_ignore_start("unused_signal")
signal attack_started(attacker: Node, kind: StringName)
## After modifiers, with the amount really lost.
signal entity_damaged(entity: Node, info: DamageInfo)
signal entity_healed(entity: Node, amount: float)
## Emitted once per death, before the entity is removed.
signal entity_died(entity: Node, info: DamageInfo)
## Such as &"bleeding" or &"fracture".
signal wound_changed(entity: Node, wound: StringName, active: bool)
