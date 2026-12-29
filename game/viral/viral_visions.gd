class_name ViralVisions
extends Node
## What the infection makes the player hear and see: ripples of sounds nobody made, and figures
## that are not there. Runs while a run is played. Infected notice none of it.

const GROUP: StringName = &"viral_visions"
const STREAM: StringName = &"viral_visions"
const SOUNDS: Array[StringName] = [
	&"sfx.infected.husk_step",
	&"sfx.infected.husk_notice",
	&"sfx.infected.sprinter_step",
	&"sfx.viral.whisper",
	&"sfx.world.knock"
]
## Room that a figure needs around it, in metres.
const BODY_M: float = 0.4

## Counts down in shares of the usual pause, so that a change of state counts at once.
var _until_ripple: float = 1.0
var _until_phantom: float = 1.0
var _tuning: TuningTable = ViralLoad.tuning()


static func current(tree: SceneTree) -> ViralVisions:
	return tree.get_first_node_in_group(GROUP) as ViralVisions


static func is_open_ground(near: Node2D, at: Vector2, level: Layers.Level) -> bool:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(BODY_M)
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP], level
	)
	return near.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	var player: Node2D = _player()
	var viral: ViralLoad = ViralLoad.of(player) if player != null else null
	if viral == null or HealthComponent.of(player).is_dead():
		return
	var minutes: float = delta / 60.0
	_until_ripple -= minutes * viral.effect(&"false_ripples_per_minute")
	if _until_ripple <= 0.0:
		_until_ripple = _pause()
		make_ripple()
	_until_phantom -= minutes * viral.effect(&"phantoms_per_minute")
	if _until_phantom <= 0.0:
		_until_phantom = _pause()
		show_phantom()


## A sound from somewhere out of sight. Returns false when the player sees every place tried.
func make_ripple() -> bool:
	var player: Node2D = _player()
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if player == null or senses == null:
		return false
	var level: Layers.Level = LevelBody.level_of(player)
	for _try: int in _tuning.integer("visions.tries"):
		var at: Vector2 = _place_around(player, "ripple")
		if senses.field.sees(senses, at, level, 1.0):
			continue
		(Events.domain(&"audio") as AudioEvents).ripple_requested.emit(
			at, level, _random().randf_range(0.3, 0.8)
		)
		if _random().randf() < _tuning.number("visions.ripple_sound_chance"):
			var sound: StringName = SOUNDS[_random().randi_range(0, SOUNDS.size() - 1)]
			Services.audio.play_at(sound, at, level)
		return true
	return false


## A figure in plain sight. Returns null when there is no room or there are enough already.
func show_phantom() -> ViralPhantom:
	var player: Node2D = _player()
	var senses: SensesSystem = SensesSystem.current(get_tree())
	var most: int = _tuning.integer("visions.phantom_most")
	if player == null or senses == null:
		return null
	if get_tree().get_node_count_in_group(ViralPhantom.GROUP) >= most:
		return null
	var level: Layers.Level = LevelBody.level_of(player)
	for _try: int in _tuning.integer("visions.tries"):
		var at: Vector2 = _place_around(player, "phantom", senses.field.half_angle)
		if not senses.field.sees(senses, at, level, 1.0) or not is_open_ground(player, at, level):
			continue
		var phantom: ViralPhantom = ViralPhantom.create(level)
		phantom.position = at
		WorldRoot.current(get_tree()).level_container(level).add_child(phantom)
		return phantom
	return null


## A random place at the distance of this kind of vision, within an angle of the facing.
func _place_around(player: Node2D, kind: String, half_angle: float = PI) -> Vector2:
	var near: float = _tuning.number("visions.%s_near_m" % kind)
	var far: float = _tuning.number("visions.%s_far_m" % kind)
	var angle: float = player.global_rotation + _random().randf_range(-half_angle, half_angle)
	var distance: float = Units.m(_random().randf_range(near, far))
	return player.global_position + Vector2.from_angle(angle) * distance


func _pause() -> float:
	return _random().randf_range(0.5, 1.5)


func _random() -> RandomNumberGenerator:
	return Rng.stream(STREAM)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
