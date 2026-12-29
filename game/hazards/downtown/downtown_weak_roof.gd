class_name DowntownWeakRoof
extends Node2D
## A `weak_roof size=<width>x<height>` marker: rotten roof, from this cell to the right and down.
## Careful steps are always safe. Running and landing on it wear it out for good, and in the end
## it falls in with everybody on it. The hole stays open, as one more way into the building.

const GROUP: StringName = &"weak_roofs"
const SAFE: Array[PlayerMotor.Gait] = [PlayerMotor.Gait.IDLE, PlayerMotor.Gait.WALK]
const FLAT_Z: int = -12
const CRACKS: int = 9
const STAIN: Color = Color(0.05, 0.05, 0.055, 0.42)
const CRACK: Color = Color(0.01, 0.01, 0.012, 0.9)
const HOLE: Color = Color(0.012, 0.012, 0.016)
const BROKEN_EDGE: Color = Color(0.33, 0.31, 0.29)

## From 0, sound, to 1, when it falls in.
var strain: float = 0.0
var is_open: bool = false
## In world units, around this node.
var size: Vector2 = Vector2.ZERO

var _saveable: Saveable = Saveable.new()
var _noise: NoiseEmitter = NoiseEmitter.new()
var _was_on_it: bool = false
var _tuning: TuningTable = Content.tuning(&"brennock")


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(_saveable)
	add_child(_noise)


func map_setup(marker: MapMarker) -> void:
	var sides: PackedStringArray = marker.text("size", "3x3").split("x")
	var cells: Vector2 = Vector2(sides[0].to_float(), sides[1].to_float())
	setup(marker.save_id, cells)
	position += (cells - Vector2.ONE) * Units.PER_METRE / 2.0


## One without a map, around its own position.
func setup(save_id: StringName, size_m: Vector2) -> void:
	_saveable.save_id = save_id
	size = size_m * Units.PER_METRE


func _ready() -> void:
	add_to_group(GROUP)
	z_index = FLAT_Z
	light_mask = Layers.light_bit(level())


func level() -> Layers.Level:
	return LevelBody.level_of(self)


func covers(point: Vector2) -> bool:
	return Rect2(global_position - size / 2.0, size).has_point(point)


## How many of the warnings a strain has gone past.
static func stage_of(value: float, warnings: Array[float]) -> int:
	return warnings.filter(func(at: float) -> bool: return value >= at).size()


func _physics_process(delta: float) -> void:
	if is_open:
		return
	var added: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(Groups.PLAYER):
		added += _strain_of_player(node as PlayerController, delta)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.velocity.length() > 1.0 and _carries(infected):
			added += _tuning.number("weak_roof.infected_per_s") * delta
	if added > 0.0:
		wear(added)


func _strain_of_player(player: PlayerController, delta: float) -> float:
	if player == null or not _carries(player):
		_was_on_it = false
		return 0.0
	var moves: TraversalComponent = TraversalComponent.of(player)
	if moves != null and moves.is_moving():
		# In the air. What counts is the landing.
		_was_on_it = false
		return 0.0
	var added: float = 0.0
	if not _was_on_it and moves != null and moves.landed_seconds() < delta * 2.0:
		added = _tuning.number("weak_roof.landing")
	_was_on_it = true
	if player.motor.gait not in SAFE:
		var gait: StringName = PlayerMotor.GAIT_NAMES[player.motor.gait]
		added += _tuning.number("weak_roof.%s_per_s" % gait) * delta
	return added


func _carries(body: Node2D) -> bool:
	return LevelBody.level_of(body) == level() and covers(body.global_position)


func wear(amount: float) -> void:
	if is_open:
		return
	var warnings: Array[float] = _tuning.numbers("weak_roof.warnings")
	var before: int = stage_of(strain, warnings)
	strain = minf(strain + amount, 1.0)
	queue_redraw()
	if strain >= 1.0:
		collapse()
	elif stage_of(strain, warnings) > before:
		Services.audio.play_at(&"sfx.brennock.roof_groan", global_position, level())
		_noise.emit_noise(&"noise.brennock.roof_groan")
		Events.fx.shake_requested.emit(0.2, 0.2)


func collapse() -> void:
	if is_open:
		return
	is_open = true
	strain = 1.0
	Services.audio.play_at(&"sfx.brennock.roof_falls", global_position, level())
	_noise.emit_noise(&"noise.brennock.roof_falls")
	Events.fx.shake_requested.emit(0.6, 0.35)
	for at: Layers.Level in [Layers.Level.ROOF, Layers.Level.STREET]:
		Events.fx.effect_requested.emit(&"fx.dust", global_position, at, {})
	for group: StringName in [Groups.PLAYER, Groups.INFECTED]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body != null and _carries(body):
				_drop.call_deferred(body)
	_open_up.call_deferred()


## The player falls like after a drop, so rolling out of it helps as usual.
func _drop(body: Node2D) -> void:
	var moves: TraversalComponent = TraversalComponent.of(body)
	var to: Vector2 = _floor_below(body)
	if moves != null:
		var fall: TraversalMove = TraversalMove.create(
			TraversalMove.DROP, body.global_position, to, level()
		)
		fall.level_to = Layers.Level.STREET
		moves.perform(fall)
		return
	WorldRoot.current(get_tree()).change_level(body, Layers.Level.STREET)
	body.global_position = to
	var hurt: DamageInfo = DamageInfo.create(
		_tuning.number("weak_roof.infected_damage"), DamageInfo.FALL
	)
	hurt.level = Layers.Level.STREET
	hurt.position = to
	HealthComponent.of(body).apply_damage(hurt)


## The closest place in the room below where somebody can stand.
func _floor_below(body: Node2D) -> Vector2:
	var probe: TraversalProbe = TraversalProbe.new(body, 11.0)
	var at: Vector2 = body.global_position
	if probe.can_stand(at, Layers.Level.STREET):
		return at
	for ring: int in range(1, 13):
		for turn: int in 16:
			var spot: Vector2 = at + Vector2.from_angle(turn * TAU / 16.0) * Units.m(ring * 0.5)
			if probe.can_stand(spot, Layers.Level.STREET):
				return spot
	return at


## Nobody walks over the hole any more, but it can be jumped, or dropped into.
func _open_up() -> void:
	queue_redraw()
	var hole: StaticBody2D = StaticBody2D.new()
	hole.collision_layer = Layers.bit(Layers.Category.GAP, level())
	hole.collision_mask = 0
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = box
	hole.add_child(shape)
	add_child(hole)


func save_state() -> Dictionary:
	return {"strain": strain, "open": is_open}


func load_state(state: Dictionary) -> void:
	strain = state.get("strain", 0.0) as float
	if (state.get("open", false) as bool) and not is_open:
		is_open = true
		_open_up()
	queue_redraw()


# --- The picture. Its cracks follow from the save ID, so they stay where they were.


func _draw() -> void:
	var random: RandomNumberGenerator = Rng.fixed(&"weak_roofs", _saveable.save_id)
	var outline: PackedVector2Array = _ragged(random, 0.94 if is_open else 0.86)
	if is_open:
		draw_colored_polygon(outline, HOLE)
		outline.append(outline[0])
		draw_polyline(outline, BROKEN_EDGE, 3.0)
		return
	draw_colored_polygon(outline, STAIN)
	var shown: int = 3 + roundi(strain * (CRACKS - 3))
	for index: int in CRACKS:
		var line: PackedVector2Array = _crack(random)
		if index < shown:
			draw_polyline(line, CRACK, 1.0 + 2.0 * strain)


func _ragged(random: RandomNumberGenerator, share: float) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for step: int in 28:
		var way: Vector2 = Vector2.from_angle(TAU * step / 28.0)
		# Between a circle and a box.
		var stretch: float = lerpf(1.0, 1.0 / maxf(absf(way.x), absf(way.y)), 0.75)
		result.append(way * stretch * random.randf_range(share - 0.1, share) * size / 2.0)
	return result


func _crack(random: RandomNumberGenerator) -> PackedVector2Array:
	var at: Vector2 = Vector2(random.randf_range(-0.2, 0.2), random.randf_range(-0.2, 0.2)) * size
	var way: Vector2 = Vector2.from_angle(random.randf() * TAU)
	var result: PackedVector2Array = [at]
	for step: int in 5:
		way = way.rotated(random.randf_range(-0.7, 0.7))
		at += way * size * random.randf_range(0.05, 0.1)
		result.append(at.clamp(-size * 0.42, size * 0.42))
	return result
