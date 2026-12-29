class_name PlayerEvents
extends RefCounted
## The player character.

@warning_ignore_start("unused_signal")
signal spawned(player: Node2D)
signal died(info: DamageInfo)
signal respawned(player: Node2D)
## Such as &"vault" or &"climb".
signal traversal_performed(move: StringName)
## Traversal Flow, 0 to 3.
signal flow_tier_changed(tier: int)
