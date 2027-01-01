class_name CombatMarks
extends Node2D
## Marks follow the animated sockets even when a sheet replaces all the joint sprites.

var _rig: ArtRig
var _marks: Dictionary[StringName, Sprite2D] = {}
var _arm: StringName = &""
var _drag := false


static func attach(entity: Node) -> CombatMarks:
	for child: Node in entity.get_children():
		var rig := child as ArtRig
		if rig != null and not rig.is_queued_for_deletion() and rig.has_animation(&"dead"):
			var wounds := CombatMarks.new()
			wounds._rig = rig
			wounds.process_priority = rig.process_priority + 1
			rig.add_child(wounds)
			return wounds
	return null


func clear() -> void:
	_rig.injury = Callable()
	hide()
	set_process(false)
	queue_free()


func update_harm(body: CombatBody, info: DamageInfo) -> void:
	if body.is_broken(CombatDamage.ARMS) and _arm == &"":
		_arm = _side(info, &"hand_l", &"hand_r")
	_drag = body.is_broken(CombatDamage.LEGS) and not _rig.has_animation(&"crawl")
	if _arm != &"" or _drag:
		_rig.injury = _limp
	if info == null or CombatImpact.was_blocked(info):
		return
	if info.type not in [DamageInfo.BLUNT, DamageInfo.BITE, DamageInfo.SLASH, DamageInfo.PIERCE]:
		return
	var target := &"torso"
	match info.limb:
		CombatDamage.HEAD:
			target = &"head"
		CombatDamage.ARMS:
			target = _side(info, &"hand_l", &"hand_r")
		CombatDamage.LEGS:
			target = _side(info, &"leg_l", &"leg_r")
	if _rig.socket(target) == null:
		return
	if not _marks.has(target):
		var id := StringName("sprite.fx.blood_splat_%d" % (1 + _marks.size() % 3))
		var spot := Assets.sprite(id)
		spot.scale *= .3 if target == &"torso" else .21
		spot.light_mask = _rig.socket(target).light_mask
		add_child(spot)
		_marks[target] = spot
	_marks[target].rotation = info.direction.angle() - global_rotation
	place_marks()


func _side(info: DamageInfo, left: StringName, right: StringName) -> StringName:
	if info == null:
		return left
	if info.position != Vector2.ZERO:
		return left if _rig.to_local(info.position).y < 0 else right
	return left if info.direction.rotated(-_rig.global_rotation).y > 0 else right


func _limp(pose: PackedVector3Array) -> void:
	var parts := _rig.def.targets
	if _arm != &"" and parts.has(_arm):
		var side := 1 if _arm == &"hand_r" else -1
		pose[parts[_arm]] = Vector3(Units.m(-.56), Units.m(.15 * side), side * 1.8)
	if _drag:
		for leg: StringName in [&"leg_l", &"leg_r"]:
			if parts.has(leg):
				var side := 1 if leg == &"leg_r" else -1
				pose[parts[leg]] = Vector3(Units.m(-.18), Units.m(.05 * side), PI - side * .25)
		pose[parts[&"torso"]].x += Units.m(.08)


func _process(_delta: float) -> void:
	place_marks()


func place_marks() -> void:
	for target: StringName in _marks:
		var at := _rig.socket(target).global_position
		if target in [&"hand_l", &"hand_r"]:
			at = at.lerp(_rig.socket(&"torso").global_position, .24)
		_marks[target].global_position = at
