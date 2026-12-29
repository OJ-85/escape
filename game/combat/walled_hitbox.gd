class_name WalledHitbox
extends Hitbox
## A hitbox that does not reach through walls and closed doors on its level.


func _try_hit(hurtbox: Hurtbox) -> void:
	if not _is_walled_off(hurtbox):
		super(hurtbox)


## A door or barricade is solid itself, so it does not shield itself.
func _is_walled_off(hurtbox: Hurtbox) -> bool:
	var walls: int = Layers.bit(Layers.Category.SOLID, LevelBody.level_of(self))
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, hurtbox.global_position, walls
	)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return false
	return Components.entity_of(found["collider"] as Node) != Components.entity_of(hurtbox)
