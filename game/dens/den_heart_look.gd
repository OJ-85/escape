class_name DenHeartLook
extends Node
## A heart is cut with an interaction. These contacts only affect its picture.

var recoil := Vector2.ZERO
var _heart: DenGrowth
var _level: Layers.Level
var _area := CircleShape2D.new()


func _ready() -> void:
	_heart = get_parent() as DenGrowth
	_area.radius = 22.
	_level = LevelBody.level_of(_heart)
	Events.senses.noise_emitted.connect(_swing)
	var world := WorldRoot.current(get_tree())
	if world != null:
		world.level_container(_level).child_entered_tree.connect(_shot)


func _shot(node: Node) -> void:
	var shot := node as WeaponTracer
	if shot == null or _heart.is_cut or shot.points.size() < 2:
		return
	var a := shot.to_global(shot.points[0])
	var b := shot.to_global(shot.points[1])
	var at := Geometry2D.get_closest_point_to_segment(_heart.global_position, a, b)
	if at.distance_to(_heart.global_position) <= _area.radius:
		bleed(a.direction_to(b))


func _swing(sound: NoiseEvent) -> void:
	if sound.id != &"noise.combat.swing" or sound.level != _level or _heart.is_cut:
		return
	if not is_instance_valid(sound.source):
		return
	var arc := sound.source.find_children("*", "MeleeHitbox", true, false)
	for node: Node in arc:
		var box := node as MeleeHitbox
		for owner_id: int in box.get_shape_owners():
			var pose := box.global_transform * box.shape_owner_get_transform(owner_id)
			for i: int in box.shape_owner_get_shape_count(owner_id):
				var sector := box.shape_owner_get_shape(owner_id, i)
				if not _area.collide(_heart.global_transform, sector, pose):
					continue
				var at := _heart.global_position
				if SightQuery.is_clear(_heart, sound.position, at, _level):
					bleed(sound.position.direction_to(at))
					return


func bleed(direction: Vector2) -> void:
	if recoil.length_squared() > 2.:
		return
	recoil = direction * (1. if AccessFlash.is_calm() else 4.)
	Events.fx.effect_requested.emit(
		&"fx.combat.hit",
		_heart.global_position,
		_level,
		{"direction": direction, "type": DamageInfo.SLASH}
	)


static func withdraw(parent: Node, picture: Sprite2D, heart: bool) -> void:
	picture.process_mode = Node.PROCESS_MODE_DISABLED
	picture.z_index += 1
	var death := parent.create_tween().set_parallel()
	var time := .63 if heart else .31
	var at := picture.position + (Vector2.ZERO if heart else Vector2(0, -11))
	death.tween_property(picture, "position", at, time)
	death.tween_property(
		picture, "scale", picture.scale * (Vector2(.83, .25) if heart else Vector2(.35, .35)), time
	)
	death.tween_property(picture, "modulate:a", 0., time * .65).set_delay(time * .35)
	death.chain().tween_callback(picture.queue_free)
