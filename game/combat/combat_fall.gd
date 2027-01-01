class_name CombatFall
extends Node
## One fall per body. The last pose is drawn once including its clothing and wounds.
## Only the drawing turns to find a way down beside furniture.

const TURNS := [0., -.46, .52, -.86, .93]
const HIPS := [0., .39, -.36, -.69, .67]
const BEATS := [1., 1.12, .92, .87, 1.04]
const OBSTACLES: Array[Layers.Category] = [
	Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP
]
static var _next := 0

var finish: int
var clip: StringName
var duration: float
var turn: float
var _rig: ArtRig
var _time := 0.
var _origin: float
var _wounds: CombatMarks


static func start(rig: ArtRig, info: DamageInfo) -> CombatFall:
	if rig == null or not rig.has_animation(&"dead") or rig.has_animation(&"death_scene"):
		return null
	var fall := CombatFall.new()
	fall._rig = rig
	fall._origin = rig.rotation
	fall.finish = _next
	_next = (_next + 1) % TURNS.size()
	fall.process_priority = rig.process_priority + 2
	rig.injury = Callable()
	for child: Node in rig.get_children():
		if child is CombatMarks and not child.is_queued_for_deletion():
			fall._wounds = child as CombatMarks
	var heavy := info.knockback >= .7 or info.meta.has(&"thrower")
	heavy = heavy or info.meta.get(CombatDamage.META_MOVE, &"") in CombatBody.HEAVY_MOVES
	var shot := info.meta.has(&"weapon") and info.type == DamageInfo.PIERCE
	var across := info.direction.rotated(-rig.global_rotation).normalized().y
	fall.clip = &"dead"
	if (
		info.direction.dot(Vector2.RIGHT.rotated(rig.global_rotation)) > 0
		and rig.has_animation(&"dead_back")
	):
		fall.clip = &"dead_back"
	if heavy and rig.has_animation(&"dead_blast") and not rig.def.baked.has(fall.clip):
		fall.clip = &"dead_blast"
	fall.turn = TURNS[fall.finish] + across * (.68 if heavy else .39)
	var rate := .74 if heavy else (.85 if shot else 1.)
	fall.duration = rig.def.clips[fall.clip].seconds * rate * BEATS[fall.finish]
	rig.play(fall.clip, fall.duration)
	rig.add_child(fall)
	return fall


func _physics_process(_delta: float) -> void:
	# Give the initial push time to move the actor before measuring the floor.
	if _time >= duration * .23:
		turn = clearance(_rig, turn)
		set_physics_process(false)


static func clearance(rig: ArtRig, wanted: float) -> float:
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = Units.m(.31)
	shape.height = Units.m(1.64)
	query.shape = shape
	query.collision_mask = Layers.mask(OBSTACLES, LevelBody.level_of(rig.get_parent()))
	var space := rig.get_world_2d().direct_space_state
	for offset: float in [0., .39, -.39, .79, -.79, 1.18, -1.18, PI / 2]:
		var angle := rig.global_rotation + wanted + offset
		query.transform = Transform2D(angle + PI / 2, rig.global_position)
		if space.intersect_shape(query, 1).is_empty():
			return wanted + offset
	return wanted


func _process(delta: float) -> void:
	_time += delta
	var t := minf(1., _time / duration)
	_rig.rotation = _origin + turn * smoothstep(.26, .94, t)
	if _rig.def.baked.has(clip):
		_rig.hip_turn = HIPS[finish] * smoothstep(.35, .9, t)
		if t >= 1.:
			_rig.advance(0.)
	else:
		_pose(t)
		_seat_legs()
	if _wounds != null:
		_wounds.place_marks()
	if t >= 1.:
		set_process(false)
		_rig.set_process(false)
		if _wounds != null:
			_wounds.set_process(false)
		CombatRemains.flatten(_rig)


func _pose(share: float) -> void:
	var pose := PackedVector3Array()
	var targets := _rig.def.targets
	pose.resize(targets.size())
	_rig.def.clips[clip].add_to(pose, share, 1.)
	if finish == 0:
		_rig.draw_pose(pose)
		return
	var side := -1 if finish % 2 else 1
	var near_hand := &"hand_l" if side < 0 else &"hand_r"
	var far_hand := &"hand_r" if side < 0 else &"hand_l"
	var knee := &"leg_l" if side < 0 else &"leg_r"
	var weight := smoothstep(.25, .86, share)
	# Roll onto a tucked elbow or throw an arm out to catch the ground.
	var roll := finish <= 2
	if targets.has(near_hand):
		var reach := (
			Vector3(-.44, -.14 * side, 1.8 * side)
			if roll
			else Vector3(-.27, .49 * side, 1.5 * side)
		)
		_settle(pose, targets[near_hand], reach, weight)
	if targets.has(far_hand):
		var reach := (
			Vector3(.06, -.15 * side, -.6 * side) if roll else Vector3(-.65, 0., -2.6 * side)
		)
		_settle(pose, targets[far_hand], reach, smoothstep(.41, .98, share))
	if targets.has(knee):
		pose[targets[knee]] += Vector3(0., Units.m(.105 * side), side * .76) * weight
	if targets.has(&"head"):
		pose[targets[&"head"]].z += weight * side * .54
	_rig.draw_pose(pose)


func _settle(pose: PackedVector3Array, index: int, reach: Vector3, weight: float) -> void:
	var target := Vector3(Units.m(reach.x), Units.m(reach.y), reach.z)
	pose[index] = pose[index].lerp(target, weight)


## The painted leg starts at its hip. Large offsets in a roll can pull that
## pivot clear of the coat even when the boots land in the right place.
func _seat_legs() -> void:
	var centre := _rig.socket(&"torso").position
	var reach := Units.m(.32 if _rig.rig_id == &"rig.crawler" else .21)
	for leg: StringName in [&"leg_l", &"leg_r"]:
		var joint := _rig.socket(leg)
		if joint != null:
			joint.position = centre + (joint.position - centre).limit_length(reach)
