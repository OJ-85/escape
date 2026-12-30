class_name CombatCamera
extends Node
## Brings the view closer while somebody hunts the player, so that wind-ups can be read. Only as
## close as leaves every hunter nearby in the picture, and not in a boss fight, where the whole
## arena matters. Numbers are in `camera` of content/tuning/combat.json, and there is a setting.

const SETTING: StringName = &"setting.combat.close_camera"
const SOURCE: StringName = &"combat"
const LOOK_SECONDS: float = 0.2

var _player: PlayerController = null
var _until_look: float = 0.0
var _linger: float = 0.0
## Width of the view in metres that it goes for.
var _width: float = 0.0
var _factor: float = 1.0


func _ready() -> void:
	_player = Components.entity_of(self) as PlayerController
	set_process(_player != null)


func _process(delta: float) -> void:
	_until_look -= delta
	_linger -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		_look()
	var wide: float = Content.tuning(&"player").number("camera.view_width_m")
	var is_close: bool = _linger > 0.0 and Settings.value(SETTING) as bool
	var goal: float = wide / _width if is_close else 1.0
	_factor = lerpf(_factor, goal, 1.0 - exp(-_number("ease_rate") * delta))
	if absf(_factor - 1.0) < 0.002:
		_player.camera.clear_zoom_factor(SOURCE)
	else:
		_player.camera.set_zoom_factor(SOURCE, _factor)


func _look() -> void:
	var hunters: Array[Node2D] = _hunters()
	if hunters.is_empty():
		return
	var offsets: Array[Vector2] = []
	for hunter: Node2D in hunters:
		offsets.append((hunter.global_position - _player.global_position) / Units.PER_METRE)
		if _is_boss(hunter):
			_linger = 0.0
			return
	_linger = _number("linger_seconds")
	var wide: float = Content.tuning(&"player").number("camera.view_width_m")
	_width = width_for(offsets, _number("margin_m"), _number("view_width_m"), wide)


## The narrowest view, in metres, that shows everything at these distances from its middle.
static func width_for(
	offsets: Array[Vector2], margin: float, narrowest: float, widest: float
) -> float:
	var window: Vector2 = Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width") as float,
		ProjectSettings.get_setting("display/window/size/viewport_height") as float
	)
	var needed: float = narrowest
	for offset: Vector2 in offsets:
		needed = maxf(needed, (absf(offset.x) + margin) * 2.0)
		needed = maxf(needed, (absf(offset.y) + margin) * 2.0 * window.aspect())
	return minf(needed, widest)


func _hunters() -> Array[Node2D]:
	var result: Array[Node2D] = []
	var system: StealthSystem = StealthSystem.current(get_tree())
	if system == null:
		return result
	for watcher: StealthWatcher in system.watchers():
		if not is_instance_valid(watcher.body) or watcher.mood() != StealthWatcher.Mood.HUNTING:
			continue
		var distance: float = watcher.body.global_position.distance_to(_player.global_position)
		var is_level: bool = LevelBody.level_of(watcher.body) == LevelBody.level_of(_player)
		if is_level and distance <= Units.m(_number("near_m")):
			result.append(watcher.body)
	return result


func _is_boss(hunter: Node2D) -> bool:
	var infected: Infected = hunter as Infected
	return infected != null and infected.def.has_tag(&"boss")


func _number(key: String) -> float:
	return CombatDamage.tuning().number("camera." + key)
