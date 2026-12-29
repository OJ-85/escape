class_name HideoutCover
extends Node
## Part of the player: strikes do not reach through standing boards, so they can be mended
## from behind while something beats on them.


func _ready() -> void:
	# First, so that armour and blocking are not spent on a hit that never arrives.
	HealthComponent.of(self).modifiers.push_front(_stop_at_boards)


func _stop_at_boards(info: DamageInfo) -> void:
	if not is_instance_valid(info.source) or not info.source is Node2D:
		return
	var player: Node2D = Components.entity_of(self) as Node2D
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		(info.source as Node2D).global_position,
		player.global_position,
		Layers.bit(Layers.Category.SOLID, LevelBody.level_of(player))
	)
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit["collider"] is HideoutBarricade:
		info.amount = 0.0
		info.stagger = 0.0
		info.knockback = 0.0
