class_name SensesSystem
extends Node2D
## World system for the player's sight and for how lit everything is. It writes every
## LightSensor, hides creatures the player cannot see and scores how visible the player is.

signal player_visibility_changed(visibility: float)

## Creatures are in these groups. Only they vanish outside the player's sight.
const CREATURE_GROUPS: Array[StringName] = [Groups.INFECTED, Groups.HUMAN]
const MEASURED: StringName = &"_senses_measured"
const SHOWN: StringName = &"_senses_shown"
## Whether the player saw it when that was last worked out, as the alpha it fades to.
const TARGET: StringName = &"_senses_target"
## In a crowd, each creature is looked at in one of so many frames.
const TURNS: int = 2
const CROWD: int = 20
## Physics ticks after which the rays are cast again for a player who stands still, because
## doors open and things move.
const RECAST_TICKS: int = 6

## What the player sees. Other features may raise its night_vision.
var field: SightField = SightField.new()
## How easy the player is to see, from 0 to 1.
var visibility: float = 1.0

## Multiplies how far the player sees, on top of the weather. For wounds, perks and mutations.
var sight_scale: float = 1.0

var _creature_radius: float = 0.0
var _modifiers: Dictionary[StringName, float] = {}
var _lighting: LightingSystem = null
var _shadows: CreatureShadows = CreatureShadows.new()
var _overlay: SightOverlay = SightOverlay.new()
var _unseen: UnseenMask = UnseenMask.new()
var _last_position: Vector2 = Vector2.INF
var _next_sensor: int = 0
var _turn: int = 0
## Where from, which way, how far and on which level the rays were last cast.
var _last_cast: Array = []
var _since_cast: int = 0
var _was_presented: bool = false
var _tuning: TuningTable = Content.tuning(&"senses")


## The senses of the current world, or null in menus.
static func current(tree: SceneTree) -> SensesSystem:
	var world: WorldRoot = WorldRoot.current(tree)
	return world.get_node_or_null(^"Senses") as SensesSystem if world != null else null


## The score behind `visibility`, from 0 (unseen) to 1.
static func score(exposure: float, speed_mps: float, scale_by: float = 1.0) -> float:
	var tuning: TuningTable = Content.tuning(&"senses")
	var lit: float = lerpf(tuning.number("visibility.in_darkness"), 1.0, exposure)
	var pace: float = clampf(speed_mps / tuning.number("visibility.full_speed_mps"), 0.0, 1.0)
	var motion: float = lerpf(tuning.number("visibility.standing_still"), 1.0, pace)
	return clampf(lit * motion * scale_by, 0.0, 1.0)


func _ready() -> void:
	_lighting = LightingSystem.current(get_tree())
	add_child(_overlay)
	add_child(_shadows)
	_overlay.hide()
	# After movement in the physics step, and after the lighting in the frame.
	process_physics_priority = 100
	process_priority = 100


func _physics_process(delta: float) -> void:
	_measure_some()
	var player: Node2D = _player()
	if player == null:
		return
	_measure(LightSensor.of(player))
	_look(player)
	_score_player(player, delta)


func _process(delta: float) -> void:
	var player: Node2D = _player()
	var presented: bool = _lighting.presented and player != null
	_overlay.visible = presented and not field.cone_rays.is_empty()
	_shadows.visible = presented
	if presented:
		_shadows.cast(TorchLight.of(player), field.level)
		_overlay.fill_screen()
		_show_creatures(delta)
	elif _was_presented:
		_show_all_creatures()
	_was_presented = presented


## Whether the player sees this entity right now.
func player_sees(entity: Node2D) -> bool:
	if _player() == null:
		return false
	var place: Vector2 = entity.global_position
	var level: Layers.Level = LevelBody.level_of(entity)
	if not field.covers(place, level, _creature_radius):
		return false
	var exposure: float = exposure_of(entity)
	if field.sees(self, place, level, exposure):
		return true
	# A shoulder that sticks out from behind a wall is enough.
	var side: Vector2 = field.origin.direction_to(place).orthogonal() * _creature_radius
	return (
		field.sees(self, place + side, level, exposure)
		or field.sees(self, place - side, level, exposure)
	)


## Shows the creatures that a sudden light has just caught. It is gone before the usual round of
## measuring and fading would get to them. They fade out again by themselves.
func flash(at: Vector2, reach: float) -> void:
	if not _lighting.presented:
		return
	for creature: Node2D in _creatures():
		if creature.global_position.distance_squared_to(at) > reach * reach:
			continue
		_measure(LightSensor.of(creature))
		if player_sees(creature):
			creature.set_meta(SHOWN, 1.0)
			creature.modulate.a = 1.0


## Works for entities with and without a LightSensor.
func exposure_of(entity: Node2D) -> float:
	var sensor: LightSensor = LightSensor.of(entity)
	if sensor == null:
		return light_at(entity.global_position, LevelBody.level_of(entity), entity).x
	if not sensor.has_meta(MEASURED):
		_measure(sensor)
	return sensor.exposure


## Exposure in x and ultraviolet in y at any place.
func light_at(point: Vector2, level: Layers.Level, subject: Node = null) -> Vector2:
	return LightMeter.measure(_lighting, point, level, subject)


## Scales the player's visibility until it is set back to 1, for crouching, tall grass or perks.
func set_visibility_modifier(id: StringName, scale_by: float) -> void:
	if is_equal_approx(scale_by, 1.0):
		_modifiers.erase(id)
	else:
		_modifiers[id] = scale_by


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


## Goes round all sensors a few at a time, so that a horde does not cost a frame.
func _measure_some() -> void:
	var sensors: Array[Node] = get_tree().get_nodes_in_group(Groups.LIGHT_SENSOR)
	for _count: int in mini(_tuning.integer("exposure.sensors_per_tick"), sensors.size()):
		_next_sensor = (_next_sensor + 1) % sensors.size()
		_measure(sensors[_next_sensor] as LightSensor)


func _measure(sensor: LightSensor) -> void:
	if sensor == null:
		return
	var entity: Node = Components.entity_of(sensor)
	var light: Vector2 = light_at(sensor.global_position, LevelBody.level_of(sensor), entity)
	sensor.set_meta(MEASURED, true)
	sensor.set_light(light.x, light.y)


func _look(player: Node2D) -> void:
	field.origin = player.global_position
	field.facing = player.global_rotation
	field.level = LevelBody.level_of(player)
	field.range_scale = sight_scale * _lighting.weather_scale("sight", "range_scale")
	field.refresh()
	_creature_radius = Units.m(_tuning.number("memory.creature_radius_m"))
	_lighting.view_level = field.level
	if not _lighting.presented:
		return
	var view: Array = [field.origin, field.facing, field.full_range, field.level]
	_since_cast += 1
	if view != _last_cast or _since_cast >= RECAST_TICKS:
		field.cast(self)
		_last_cast = view
		_since_cast = 0
		_unseen.look(self, field)
	_overlay.show_field(field, _unseen, _lighting)


func _score_player(player: Node2D, delta: float) -> void:
	var moved: float = 0.0
	if _last_position != Vector2.INF:
		moved = Units.to_metres(player.global_position.distance_to(_last_position)) / delta
	_last_position = player.global_position
	var scale_by: float = _lighting.weather_scale("visibility")
	for modifier: float in _modifiers.values():
		scale_by *= modifier
	var new_score: float = score(exposure_of(player), moved, scale_by)
	if not is_equal_approx(new_score, visibility):
		visibility = new_score
		player_visibility_changed.emit(visibility)


func _show_creatures(delta: float) -> void:
	var step: float = delta / _tuning.number("memory.creature_fade_seconds")
	var creatures: Array[Node2D] = _creatures()
	var turns: int = TURNS if creatures.size() > CROWD else 1
	_turn = (_turn + 1) % turns
	for index: int in creatures.size():
		var creature: Node2D = creatures[index]
		if index % turns == _turn or not creature.has_meta(TARGET):
			creature.set_meta(TARGET, 1.0 if player_sees(creature) else 0.0)
		var target: float = creature.get_meta(TARGET)
		# A creature that appears out of sight must not flash up for a moment.
		var shown: float = creature.get_meta(SHOWN, target)
		shown = move_toward(shown, target, step)
		creature.set_meta(SHOWN, shown)
		if creature.modulate.a != shown:
			creature.modulate.a = shown


func _show_all_creatures() -> void:
	for creature: Node2D in _creatures():
		creature.remove_meta(SHOWN)
		creature.remove_meta(TARGET)
		creature.modulate.a = 1.0


func _creatures() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for group: StringName in CREATURE_GROUPS:
		for node: Node in get_tree().get_nodes_in_group(group):
			if node is Node2D and not node.is_in_group(Groups.PLAYER):
				result.append(node as Node2D)
	return result
