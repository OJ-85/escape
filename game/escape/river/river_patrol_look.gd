class_name RiverPatrolLook
extends HumanMachineLook
## The gun and the eye of a patrol craft. The hull is a picture of its own, because it does not
## turn with the gun.


func _draw() -> void:
	if not _is_broken and _laser > 0.0 and _steadiness > 0.0:
		var beam: Color = EYES[2]
		beam.a = 0.12 + 0.5 * _steadiness
		draw_line(Vector2(22, 0), Vector2(_laser, 0), beam, 1.0 + _steadiness)
	_draw_picture(&"sprite.machines.turret_gun")
	_draw_eye(Vector2(6, 0), 3.2)
