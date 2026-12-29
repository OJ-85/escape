class_name BotFighter
extends RefCounted
## One hand-to-hand fight of a Bot: closes in, strikes, blocks, and rests when out of breath.

const STRIKE_EVERY: int = 24
const GUARD_FRAMES: int = 45
const REPATH_FRAMES: int = 15
## Shares of full stamina at which the bot stops striking, and starts again.
const TIRED: float = 0.1
const RESTED: float = 0.4
## The share it needs to block. A guard that breaks costs all breath, and the hit lands whole.
const GUARD_BREATH: float = 0.3

var _bot: Bot = null
var _enemy: Node2D = null
var _skill: float = 1.0
var _reach: float = 0.0
var _guard: int = 0
var _pause: int = 0
var _tired: bool = false
var _path: PackedVector2Array = []
var _random: RandomNumberGenerator = Rng.stream(&"bot")


func _init(bot: Bot, enemy: Node2D, skill: float, reach: float) -> void:
	_bot = bot
	_enemy = enemy
	_skill = skill
	_reach = reach


func run(frame_limit: int) -> bool:
	var own_health: HealthComponent = HealthComponent.of(_bot.player)
	var enemy_health: HealthComponent = HealthComponent.of(_enemy)
	Events.combat.attack_started.connect(_on_attack_started)
	var won: bool = false
	for frame: int in frame_limit:
		won = not is_instance_valid(_enemy) or enemy_health.is_dead()
		if won or own_health.is_dead():
			break
		_act(frame)
		await _bot.frames(1)
	Events.combat.attack_started.disconnect(_on_attack_started)
	Input.action_release(&"block")
	Input.action_release(&"attack_light")
	return won


func _act(frame: int) -> void:
	var here: Vector2 = _bot.player.global_position
	var there: Vector2 = _enemy.global_position
	var distance: float = here.distance_to(there)
	_bot.aim_at(there)
	Input.action_release(&"attack_light")
	_guard -= 1
	_pause -= 1
	if _guard > 0:
		Input.action_press(&"block")
		_bot.steer(Vector2.ZERO)
		return
	Input.action_release(&"block")
	_update_breath()
	if _tired:
		_bot.steer(there.direction_to(here) if distance < _reach * 3.0 else Vector2.ZERO)
	elif distance > _reach:
		_bot.steer(here.direction_to(_next_point(frame, here, there)))
	else:
		_bot.steer(Vector2.ZERO)
		if _pause <= 0:
			_pause = STRIKE_EVERY
			Input.action_press(&"attack_light")


func _next_point(frame: int, here: Vector2, there: Vector2) -> Vector2:
	if frame % REPATH_FRAMES == 0:
		_path = _bot.path_to(there)
	while not _path.is_empty() and here.distance_to(_path[0]) < Bot.CORNER_REACH:
		_path.remove_at(0)
	return there if _path.is_empty() else _path[0]


func _update_breath() -> void:
	_tired = _breath() < (RESTED if _tired else TIRED)


## The share of stamina that is left.
func _breath() -> float:
	var stamina: MeterComponent = MeterComponent.of(_bot.player, MeterComponent.STAMINA)
	return stamina.value / stamina.maximum if stamina != null else 1.0


func _on_attack_started(attacker: Node, _kind: StringName) -> void:
	if attacker == _enemy and _random.randf() < _skill and _breath() >= GUARD_BREATH:
		_guard = GUARD_FRAMES
