class_name AudioRipples
extends Control
## Draws sounds the player hears but does not see, as arcs around the player on the side the
## sound comes from. Louder is wider and brighter. A small arrow marks another height level.

var _tuning: TuningTable = Content.tuning(&"audio")
var _ripples: Array[Ripple] = []


class Ripple:
	var at: Vector2 = Vector2.ZERO
	var level: Layers.Level = Layers.Level.STREET
	## From 0 to 1.
	var loudness: float = 0.0
	var age: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.senses.noise_emitted.connect(_on_noise)
	var events: AudioEvents = Events.domain(&"audio") as AudioEvents
	events.world_sound_played.connect(_on_sound)
	events.ripple_requested.connect(_add)


func _process(delta: float) -> void:
	if _ripples.is_empty():
		return
	for ripple: Ripple in _ripples:
		ripple.age += delta
	var lifetime: float = _tuning.number("ripples.seconds")
	_ripples = _ripples.filter(func(each: Ripple) -> bool: return each.age < lifetime)
	queue_redraw()


## Read only.
func ripples() -> Array[Ripple]:
	return _ripples


## The middle of a ripple's first arc, in the coordinates of this control. The direction is
## taken anew every frame, so it stays right while the player moves.
func mark_position(ripple: Ripple) -> Vector2:
	var player: Node2D = _player()
	var ring: float = minf(
		Units.m(_tuning.number("ripples.ring_m")), player.global_position.distance_to(ripple.at)
	)
	var place: Vector2 = player.global_position.move_toward(ripple.at, ring)
	return _to_local() * place


func _draw() -> void:
	var player: Node2D = _player()
	if player == null:
		return
	var centre: Vector2 = _to_local() * player.global_position
	var base: Color = get_theme_color(&"text", &"Palette")
	var gap: float = _tuning.number("ripples.gap_px")
	var arcs: int = _tuning.integer("ripples.arcs")
	for ripple: Ripple in _ripples:
		var mark: Vector2 = mark_position(ripple) - centre
		var progress: float = ripple.age / _tuning.number("ripples.seconds")
		var strength: float = lerpf(0.35, 1.0, ripple.loudness) * (1.0 - progress)
		var half: float = deg_to_rad(
			lerpf(
				_tuning.number("ripples.narrow_degrees"),
				_tuning.number("ripples.wide_degrees"),
				ripple.loudness
			)
		)
		for index: int in arcs:
			# The arcs run towards the player, like the sound does.
			var radius: float = mark.length() + (index + 0.5 - progress) * gap
			var alpha: float = strength * (1.0 - float(index) / arcs)
			var from: float = mark.angle() - half
			var width: float = lerpf(2.0, 5.0, ripple.loudness)
			draw_arc(centre, radius, from, from + half * 2.0, 24, Color(base, alpha), width, true)
		var steps: int = ripple.level - LevelBody.level_of(player)
		if steps != 0:
			var tip: Vector2 = centre + mark - mark.normalized() * gap
			_draw_arrow(tip, signi(steps), Color(base, strength))


func _draw_arrow(at: Vector2, up: int, colour: Color) -> void:
	var points: PackedVector2Array = [Vector2(-7, 4 * up), Vector2(0, -4 * up), Vector2(7, 4 * up)]
	for index: int in points.size():
		points[index] += at
	draw_polyline(points, colour, 3.0, true)


func _on_noise(noise: NoiseEvent) -> void:
	if noise.source != null and noise.source == _player():
		return
	_hear(noise)


func _on_sound(def: AudioSoundDef, at: Vector2, level: Layers.Level) -> void:
	if def.ripple_m <= 0.0:
		return
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.level = level
	noise.radius_m = def.ripple_m
	_hear(noise)


func _hear(noise: NoiseEvent) -> void:
	var player: Node2D = _player()
	if player == null:
		return
	var loudness: float = noise.loudness_at(player.global_position, LevelBody.level_of(player))
	if loudness > 0.0 and not _is_seen(player, noise.position, noise.level):
		_add(noise.position, noise.level, loudness)


func _is_seen(player: Node2D, at: Vector2, level: Layers.Level) -> bool:
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if senses != null:
		return senses.field.sees(senses, at, level, senses.light_at(at, level).x)
	if level != LevelBody.level_of(player):
		return false
	return SightQuery.is_clear(player, player.global_position, at, level)


func _add(at: Vector2, level: Layers.Level, loudness: float) -> void:
	# A noise and its sound come at the same moment and are one thing to the player.
	for other: Ripple in _ripples:
		var is_repeat: bool = (
			other.level == level
			and other.age < _tuning.number("ripples.merge_seconds")
			and other.at.distance_to(at) < Units.m(_tuning.number("ripples.merge_m"))
		)
		if is_repeat:
			other.loudness = maxf(other.loudness, loudness)
			return
	if _ripples.size() >= _tuning.integer("ripples.maximum"):
		_ripples.pop_front()
	var ripple: Ripple = Ripple.new()
	ripple.at = at
	ripple.level = level
	ripple.loudness = clampf(loudness, 0.0, 1.0)
	_ripples.append(ripple)
	queue_redraw()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


## From the world to this control, which the interface scale may have resized.
func _to_local() -> Transform2D:
	return (
		get_global_transform_with_canvas().affine_inverse() * get_viewport().get_canvas_transform()
	)
