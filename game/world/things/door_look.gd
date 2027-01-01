class_name DoorLook
extends RefCounted
## The leaf turns around the hinge. Only the leaf shudders, so a hit never
## resets an unfinished swing or changes the shape guarding the threshold.

var _swing: Tween
var _push: float = 1.0
var _metal: bool = false


func pose(door: MapDoor, health: HealthComponent, along: float) -> void:
	var hinge: Node2D = door.visual
	_metal = door.marker != null and door.marker.text("key") != ""
	if _swing != null:
		_swing.kill()
	hinge.position = Vector2(-Units.PER_METRE / 2.0, 0.0).rotated(along)
	hinge.rotation = along
	if door.is_broken:
		door.show_sprite(&"sprite.world.door_scrap" if _metal else &"sprite.world.door_broken")
		return
	if door.is_open:
		hinge.rotation -= PI / 2.0
	_draw_leaf(door, health)


func _draw_leaf(door: MapDoor, health: HealthComponent) -> void:
	door.show_sprite(&"sprite.world.door_metal" if _metal else &"sprite.world.door")
	# Children of the scaled leaf use art pixels from the hinge.
	var leaf := door.visual.get_child(0) as Sprite2D
	var fraction: float = health.health / health.max_health
	var marks: int = clampi(4 - ceili(4.0 * fraction), 0, 3)
	for i: int in marks:
		var mark: Sprite2D = ThingMotion.part(
			leaf,
			&"sprite.world.dent" if _metal else &"sprite.world.split",
			Vector2(96.0 - 38.0 * i, 0)
		)
		mark.scale = Vector2.ONE
		mark.rotation = 0.52 * i - 0.4
	if door.is_locked:
		ThingMotion.part(leaf, &"sprite.world.padlock", Vector2(64.0, 0)).scale = Vector2.ONE


func swing(hinge: Node2D, start: float) -> void:
	var end: float = hinge.rotation
	hinge.rotation = start
	var distance: float = absf(end - start)
	_swing = hinge.create_tween()
	(
		_swing
		. tween_property(hinge, "rotation", end + 0.045 * (end - start), 0.17 * distance)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN_OUT)
	)
	_swing.tween_property(hinge, "rotation", end, 0.06).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)


func hit(info: DamageInfo, door: MapDoor, health: HealthComponent) -> void:
	var hinge: Node2D = door.visual
	_push = ThingMotion.impact(hinge, info.direction, info.source)
	if _metal:
		Services.audio.play_at(
			&"sfx.combat.parry_1", door.global_position, LevelBody.level_of(door)
		)
	if health.is_dead():
		return
	_draw_leaf(door, health)
	var leaf: Node2D = hinge.get_child(0) as Node2D
	var shake: Tween = leaf.create_tween()
	for step: float in [0.105, -0.062, 0.035, 0.0]:
		shake.tween_property(leaf, "rotation", step * _push, 0.042)


func burst(door: MapDoor) -> void:
	ThingMotion.scatter(
		door.visual, &"sprite.world.dent" if _metal else &"sprite.world.sliver", _push, 7, 16.0
	)
