class_name ScreamMark
extends Node2D
## Makes a scream visible: rings close in on the shrieker while it draws breath, and race
## outwards while it screams. So nobody needs ears to know what is coming.

const BREATH: Color = Color(0.95, 0.85, 0.55, 0.9)
const SCREAM: Color = Color(0.95, 0.4, 0.25, 0.7)
const BREATH_M: float = 2.25
const SCREAM_M: float = 7.0
const RINGS: int = 3
const WAVES_PER_S: float = 1.15
const OUTLINE := Color("241d1c")
const MARROW := Color("e1cd9e")
const ROOT := Color("8b4937")
## Over the bodies, because they would cover the breath.
const ABOVE_Z: int = 5

var _body: Infected = null
var _breath: float = 0.0
var _screaming: bool = false
var _clock: float = 0.0
var _retreating: bool = false


## Puts one on a shrieker. Loading a save sets it up a second time, so an old one goes.
static func put_on(body: Infected) -> void:
	for old: Node in body.find_children("*", "ScreamMark", false, false):
		old.queue_free()
	var mark: ScreamMark = ScreamMark.new()
	mark._body = body
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mark.material = glow
	mark.z_index = ABOVE_Z
	body.add_child(mark)


func is_shown() -> bool:
	return _screaming or _breath > 0.0


func _physics_process(delta: float) -> void:
	var was_shown := is_shown()
	var was_screaming := _screaming
	var mind := _body.behaviour as InfectedTypeBehaviour
	_breath = mind.special_share() if mind != null else 0.0
	_screaming = mind != null and mind.is_special_running()
	if was_screaming != _screaming or not is_shown():
		_clock = 0.0
	if is_shown():
		_clock += delta
	if was_shown or is_shown():
		queue_redraw()
	_follow_feet()


func _follow_feet() -> void:
	var back := _body.state == Infected.State.CHASE and _body.mover.moving
	if back:
		var forward := Vector2.from_angle(_body.global_rotation)
		back = _body.velocity.dot(forward) < -Units.m(.25)
	if back == _retreating:
		return
	var rig := _body.rig()
	if rig == null or _body.is_crawling():
		# The injury system owns the gait from the moment the legs break.
		_retreating = false
		return
	_retreating = back
	rig.set_only_gait(&"retreat" if back else &"")


func _draw() -> void:
	if not is_shown():
		return
	# Each pressure front has a heavier leading edge and a broken, drifting wake.
	for ring: int in RINGS:
		var phase := fposmod(_clock * WAVES_PER_S + float(ring) / RINGS, 1.0)
		if _screaming and _clock * WAVES_PER_S < phase:
			continue
		var strength := sin(phase * PI) * (1.0 if _screaming else .78 + .22 * _breath)
		_front(_radius(phase), strength, ring)
	var rig := _body.rig()
	if rig != null:
		var torso := rig.socket(&"torso")
		if torso != null:
			draw_set_transform(
				to_local(torso.global_position), torso.global_rotation - global_rotation
			)
			_ribs()
			draw_set_transform(Vector2.ZERO)


func _radius(phase: float) -> float:
	var travel := phase if _screaming else 1.0 - phase
	return Units.m(lerpf(.58, SCREAM_M if _screaming else BREATH_M, travel))


func _front(radius: float, strength: float, index: int) -> void:
	var tint := SCREAM if _screaming else BREATH
	var drift := .16 * sin(_clock * 2.7 + index)
	var wake := -1.0 if _screaming else 1.0
	for part: int in 5:
		var start := TAU * part / 5 + index * .57 + drift
		var points := PackedVector2Array()
		var tail := PackedVector2Array()
		for i: int in 17:
			var u := i / 16.0
			var angle := start + u * (1.03 + .11 * sin(part + index))
			var curl := sin(3 * angle - _clock * 4) + .43 * cos(7 * angle + _clock * 3)
			var along := Vector2.from_angle(angle)
			var point := along * radius * (1.0 + .035 * curl)
			points.append(point)
			if i > 2 and i < 13:
				tail.append(point + along * wake * Units.m(.083 + .067 * sin(u * PI)))
		draw_polyline(points, Color(OUTLINE, strength * .64), 4.0, true)
		draw_polyline(points, Color(tint, strength * tint.a), 2.0, true)
		draw_polyline(tail, Color(MARROW, strength * .46), 1.2, true)


func _spread() -> float:
	if _screaming:
		return .94 + .06 * cos(_clock * TAU * 3.0)
	return smoothstep(0.0, .83, _breath)


func _ribs() -> void:
	var spread := _spread()
	for sign_side: int in [-1, 1]:
		for i: int in 5:
			var direction := Vector2(0, sign_side)
			var amount := spread * (1.0 - .052 * i)
			var root := Vector2(Units.m(.106 - .053 * i), sign_side * Units.m(.084))
			var joint := (
				root + Vector2(Units.m(-.027), 0) + direction * Units.m(.101 + .103 * amount)
			)
			var tip := joint + Vector2(Units.m((2 - i) * .105 * amount - .047), 0)
			tip += direction * Units.m(.027 + .265 * amount)
			var bend := joint.lerp(tip, .54) + Vector2.LEFT * Units.m(.043 * amount)
			var hook := tip + Vector2(Units.m(.061), sign_side * Units.m(.042)) * amount
			draw_polyline(PackedVector2Array([root, joint, bend, tip, hook]), OUTLINE, 3.3, true)
			draw_line(root, joint, ROOT, 2.0, true)
			draw_polyline(PackedVector2Array([joint, bend, tip]), MARROW, 1.5, true)
			draw_line(tip, hook, MARROW, .85, true)
