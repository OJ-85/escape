class_name AccessAim
extends Node
## Aim assistance: turns the aim of the player towards an enemy that is nearly in it. Only
## towards those the player sees, so it never gives away what the dark hides. A `player`.

const SETTING: StringName = &"setting.accessibility.aim_assist"
const OFF: String = "off"
## Whoever aims with none of these pressed looks around, and is left alone unless a target is
## already nearly in the aim.
const FIGHTING: Array[StringName] = [&"attack_light", &"attack_heavy", &"block", &"shove"]

var _player: Node2D = null
## How long the player still counts as fighting.
var _fighting: float = 0.0
var _tuning: TuningTable = Content.tuning(&"accessibility")


func _ready() -> void:
	_player = Components.entity_of(self) as Node2D
	var aim: PlayerAim = _player.get_node_or_null(^"Aim") as PlayerAim
	if aim != null:
		aim.assist = assisted


func _physics_process(delta: float) -> void:
	_fighting = maxf(_fighting - delta, 0.0)
	if FIGHTING.any(func(action: StringName) -> bool: return Input.is_action_pressed(action)):
		_fighting = _tuning.number("aim_assist.fight_seconds")


## The direction to face. `wanted` is where the player aims, or zero when nothing aims.
func assisted(wanted: Vector2) -> Vector2:
	var level: String = Settings.value(SETTING) as String
	if level == OFF or (wanted == Vector2.ZERO and _fighting <= 0.0):
		return wanted
	var offsets: Array[Vector2] = _targets()
	if wanted == Vector2.ZERO:
		var near: Vector2 = nearest(offsets, Units.m(_number(level, "near_m")))
		return near.normalized()
	var cone: float = deg_to_rad(_number(level, "cone_degrees"))
	var best: Vector2 = in_cone(offsets, wanted, cone, Units.m(_number(level, "reach_m")))
	if best == Vector2.ZERO:
		return wanted
	return wanted.rotated(wanted.angle_to(best) * _number(level, "pull"))


## The offset closest to the direction, within an angle of it and a distance, or zero.
static func in_cone(
	offsets: Array[Vector2], direction: Vector2, cone: float, reach: float
) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var smallest: float = cone
	for offset: Vector2 in offsets:
		var angle: float = absf(direction.angle_to(offset))
		if offset.length() <= reach and angle <= smallest:
			smallest = angle
			best = offset
	return best


static func nearest(offsets: Array[Vector2], reach: float) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var smallest: float = reach
	for offset: Vector2 in offsets:
		if offset != Vector2.ZERO and offset.length() <= smallest:
			smallest = offset.length()
			best = offset
	return best


## From the player to every enemy in sight on the same level.
func _targets() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var system: StealthSystem = StealthSystem.current(get_tree())
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if system == null:
		return result
	for watcher: StealthWatcher in system.watchers():
		if not is_instance_valid(watcher.body) or not watcher.is_active():
			continue
		if not watcher.is_enemy():
			continue
		if LevelBody.level_of(watcher.body) != LevelBody.level_of(_player):
			continue
		if senses == null or senses.player_sees(watcher.body):
			result.append(watcher.body.global_position - _player.global_position)
	return result


func _number(level: String, key: String) -> float:
	return _tuning.number("aim_assist.%s.%s" % [level, key])
