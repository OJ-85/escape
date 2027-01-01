class_name StealthMarks
extends Control
## Shows who is about to notice the player. A mark over a creature fills as it grows surer, and
## an arc around the player points to one that the player does not see. Shapes differ as well as
## colours. While the player crouches, an eye at their feet opens with their visibility.
## Left on `auto`, creatures get marks only while the player sneaks or on the easiest
## difficulty, so that somebody who walks upright has to look and listen.

const SETTING: StringName = &"setting.interface.awareness"
const ALWAYS: String = "always"
const NEVER: String = "never"
const OUTLINE: Color = Color(0.05, 0.05, 0.06, 0.8)
const HUNTING: Color = Color(0.86, 0.24, 0.18)
const MIN_EDGE_PX: float = 0.5

## How visible each mark is, and how long its creature has been hunting.
var _shown: Dictionary[int, float] = {}
var _hunting_for: Dictionary[int, float] = {}
var _eye: float = 0.0
var _tuning: TuningTable = Content.tuning(&"stealth")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var system: StealthSystem = StealthSystem.current(get_tree())
	var setting: String = Settings.value(SETTING) as String
	visible = system != null and _player() != null and setting != NEVER
	if not visible:
		return
	var step: float = delta / _tuning.number("marks.fade_seconds")
	var hunting_limit: float = _tuning.number("marks.hunting_seconds")
	var crouch: StealthCrouch = StealthCrouch.of(_player())
	var is_sneaking: bool = crouch != null and crouch.is_sneaking
	var are_wanted: bool = setting == ALWAYS or is_sneaking or RunMode.current().id == &"story"
	var present: Dictionary[int, bool] = {}
	for watcher: StealthWatcher in system.watchers():
		if not is_instance_valid(watcher.body):
			continue
		var id: int = watcher.body.get_instance_id()
		present[id] = true
		if _shown.get(id, 0.0) <= 0.0:
			# Most of a horde has hunted for a while, and nothing about it needs to be worked out.
			if watcher.is_hunting():
				if _hunting_for.get(id, 0.0) >= hunting_limit:
					continue
			elif not are_wanted:
				_hunting_for[id] = 0.0
				continue
		var mood: StealthWatcher.Mood = watcher.mood()
		var is_hunting: bool = mood == StealthWatcher.Mood.HUNTING
		_hunting_for[id] = _hunting_for.get(id, 0.0) + delta if is_hunting else 0.0
		var is_wanted: bool = are_wanted and _wants_mark(mood, _hunting_for[id])
		var target: float = 1.0 if is_wanted else 0.0
		_shown[id] = move_toward(_shown.get(id, 0.0), target, step)
	for id: int in _shown.keys():
		if not present.has(id):
			_shown.erase(id)
			_hunting_for.erase(id)
	_eye = move_toward(_eye, 1.0 if is_sneaking else 0.0, step)
	queue_redraw()


## From 0 to 1. For tests.
func strength_of(creature: Node2D) -> float:
	return _shown.get(creature.get_instance_id(), 0.0)


## A hunt shows for a moment only. After that nobody needs telling.
func _wants_mark(mood: StealthWatcher.Mood, hunting_for: float) -> bool:
	match mood:
		StealthWatcher.Mood.CALM:
			return false
		StealthWatcher.Mood.HUNTING:
			return hunting_for < _tuning.number("marks.hunting_seconds")
	return true


func _draw() -> void:
	var system: StealthSystem = StealthSystem.current(get_tree())
	var player: Node2D = _player()
	if system == null or player == null:
		return
	var to_local: Transform2D = _to_local()
	for watcher: StealthWatcher in system.watchers():
		if not is_instance_valid(watcher.body):
			continue
		var strength: float = _shown.get(watcher.body.get_instance_id(), 0.0)
		if strength <= 0.0:
			continue
		# The senses hide creatures out of the player's sight through their alpha.
		var seen: float = watcher.body.modulate.a
		var lift: Vector2 = Vector2(0.0, -Units.m(_tuning.number("marks.lift_m")))
		_draw_mark(to_local * (watcher.body.global_position + lift), watcher, strength * seen)
		if watcher.sees_player():
			_draw_arc_to(to_local, player, watcher, strength * (1.0 - seen))
	if _eye > 0.0:
		var drop: Vector2 = Vector2(0.0, Units.m(_tuning.number("marks.eye_drop_m")))
		_draw_eye(to_local * (player.global_position + drop), _eye)


## A diamond that fills from below. A hunter's is full and has a stroke, a searcher's is empty
## and has a dot.
func _draw_mark(at: Vector2, watcher: StealthWatcher, alpha: float) -> void:
	if alpha <= 0.0:
		return
	# Shapes are built around zero. Far off the screen their corners would round to the same spot.
	draw_set_transform(at)
	var size_px: float = _tuning.number("marks.size_px")
	var mood: StealthWatcher.Mood = watcher.mood()
	var colour: Color = _colour(mood, alpha)
	var corners: PackedVector2Array = _diamond(size_px + 2.0)
	draw_colored_polygon(corners, Color(OUTLINE, OUTLINE.a * alpha))
	var share: float = 1.0 if mood == StealthWatcher.Mood.HUNTING else watcher.awareness()
	var fill: PackedVector2Array = filled(size_px, share)
	if mood != StealthWatcher.Mood.SEARCHING and not fill.is_empty():
		draw_colored_polygon(fill, colour)
	var outline: PackedVector2Array = _diamond(size_px)
	outline.append(outline[0])
	draw_polyline(outline, colour, 1.5, true)
	if mood == StealthWatcher.Mood.HUNTING:
		var ink: Color = Color(1.0, 1.0, 1.0, alpha)
		draw_line(Vector2(0.0, -5.0), Vector2(0.0, 1.0), ink, 2.0)
		draw_circle(Vector2(0.0, 4.5), 1.2, ink)
	elif mood == StealthWatcher.Mood.SEARCHING:
		draw_circle(Vector2.ZERO, 2.2, colour)
	draw_set_transform(Vector2.ZERO)


func _draw_arc_to(
	to_local: Transform2D, player: Node2D, watcher: StealthWatcher, alpha: float
) -> void:
	if alpha <= 0.0:
		return
	var centre: Vector2 = to_local * player.global_position
	var rim: Vector2 = player.global_position.move_toward(
		watcher.body.global_position, Units.m(_tuning.number("marks.ring_m"))
	)
	var arm: Vector2 = to_local * rim - centre
	if arm.length_squared() < .25:
		return
	var half: float = deg_to_rad(_tuning.number("marks.arc_degrees"))
	var width: float = lerpf(2.0, 6.0, watcher.awareness())
	var from: float = arm.angle() - half
	var colour: Color = _colour(watcher.mood(), alpha)
	draw_arc(
		centre, arm.length(), from, from + 2. * half, 16, Color(OUTLINE, alpha), width + 2., true
	)
	if watcher.is_hunting():
		var side := arm.normalized().orthogonal() * 6.
		var at := centre + arm
		draw_colored_polygon([at - side, at + side, at + arm.normalized() * 10.], colour)
	draw_arc(centre, arm.length(), from, from + 2.0 * half, 16, colour, width, true)


func _draw_eye(at: Vector2, alpha: float) -> void:
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses == null:
		return
	var half: float = _tuning.number("marks.eye_px")
	var open: float = half * 0.7 * clampf(senses.visibility, 0.0, 1.0)
	var lids: PackedVector2Array = []
	for index: int in 13:
		var x: float = lerpf(-1.0, 1.0, index / 12.0)
		lids.append(at + Vector2(x * half, -open * (1.0 - x * x)))
	for index: int in range(11, 0, -1):
		var x: float = lerpf(-1.0, 1.0, index / 12.0)
		lids.append(at + Vector2(x * half, open * (1.0 - x * x)))
	lids.append(lids[0])
	var colour: Color = Color(get_theme_color(&"text", &"Palette"), 0.9 * alpha)
	draw_polyline(lids, Color(OUTLINE, OUTLINE.a * alpha), 4.0, true)
	draw_polyline(lids, colour, 1.5, true)
	draw_circle(at, minf(open * 0.6, 3.0), colour)


func _colour(mood: StealthWatcher.Mood, alpha: float) -> Color:
	if mood == StealthWatcher.Mood.HUNTING:
		return Color(HUNTING, alpha)
	return Color(get_theme_color(&"accent", &"Palette"), alpha)


func _diamond(half: float) -> PackedVector2Array:
	return [Vector2(0.0, -half), Vector2(half, 0.0), Vector2(0.0, half), Vector2(-half, 0.0)]


## The lower part of the diamond, up to a share of its height. Empty when there is nothing to see.
## Corners closer than half a pixel become one, because the engine cannot fill a shape with
## corners on top of each other.
static func filled(half: float, share: float) -> PackedVector2Array:
	var top: float = half - 2.0 * half * clampf(share, 0.0, 1.0)
	var width: float = half - absf(top)
	if top > 0.0 and width < MIN_EDGE_PX:
		return []
	var points: PackedVector2Array = [Vector2(0.0, half)]
	if top <= -MIN_EDGE_PX:
		points.append(Vector2(-half, 0.0))
	if width < MIN_EDGE_PX:
		points.append(Vector2(0.0, -half))
	else:
		points.append(Vector2(-width, top))
		points.append(Vector2(width, top))
	if top <= -MIN_EDGE_PX:
		points.append(Vector2(half, 0.0))
	return points


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


## From the world to this control, which the interface scale may have resized.
func _to_local() -> Transform2D:
	return (
		get_global_transform_with_canvas().affine_inverse() * get_viewport().get_canvas_transform()
	)
