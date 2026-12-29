class_name RoostTactics
extends RefCounted
## Plays the fight the way the player should: wait beside a floodlight, switch it on when the
## alpha crouches, step aside while it flies, strike while it lies in the
## light, and parry its claws.

const STRIKE_EVERY: int = 40
const HEAVY_EVERY: int = 74
const HEAVY_BREATH: float = 30.0
const REACH: float = 58.0
const PEST_REACH: float = 90.0
const BREATH: float = 20.0
## It is up again as soon as the light goes out, so be gone by then.
const LEAVES_BEFORE: float = 0.7
## A guard raised this long before the claws land is a parry.
const PARRIES_BEFORE: float = 0.13
const GUARD_FRAMES: int = 16
## Nearer than this it claws instead of leaping, and only a leap brings it into the light.
const LEAP_M: float = 3.4

var _bot: Bot = null
var _alpha: Infected = null
var _pause: int = 0
## Frames for which the guard stays up, because a lunge takes a moment to arrive.
var _guard: int = 0
var _path: PackedVector2Array = []


func _init(bot: Bot, alpha: Infected) -> void:
	_bot = bot
	_alpha = alpha


func run(time_limit: float) -> void:
	for frame: int in roundi(time_limit * 60.0):
		if is_over():
			break
		await _answer_choice()
		_act(frame)
		await _bot.frames(1)
	_bot.steer(Vector2.ZERO)
	_bot.stop_aiming()
	Input.action_release(&"attack_light")
	Input.action_release(&"attack_heavy")
	Input.action_release(&"block")
	Input.action_release(&"interact")


func is_over() -> bool:
	return (
		not is_instance_valid(_alpha)
		or _alpha.state == Infected.State.DEAD
		or HealthComponent.of(_bot.player).is_dead()
	)


## Bites can bring up the choice of a mutation, which pauses the game.
func _answer_choice() -> void:
	if not _bot.tree.paused:
		return
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _bot.frames(5)


func _act(frame: int) -> void:
	Input.action_release(&"attack_light")
	Input.action_release(&"quick_heal")
	Input.action_release(&"attack_heavy")
	Input.action_release(&"block")
	_pause -= 1
	_guard -= 1
	var here: Vector2 = _bot.player.global_position
	var mind: RoostAlphaBehaviour = _alpha.behaviour as RoostAlphaBehaviour
	var lamp: RoostLight = _lamp(here)
	var pest: Infected = _nearest_pest(here)
	if _is_struck_at(here, mind) and _guard <= 0:
		_guard = GUARD_FRAMES
	if _guard > 0:
		_let_go()
		_bot.aim_at(_alpha.global_position)
		_bot.steer(Vector2.ZERO)
		Input.action_press(&"block")
	elif mind.is_flying():
		_let_go()
		_step_aside(here, mind.landing())
	elif mind.is_open():
		_let_go()
		if lamp.is_lit() and lamp.lit_seconds < LEAVES_BEFORE:
			_step_aside(here, _alpha.global_position)
		else:
			_strike(frame, here, _alpha)
	elif mind.is_special():
		_use(frame, here, lamp)
	elif pest != null and mind.seconds_to_blow() == INF:
		_let_go()
		_strike(frame, here, pest)
	elif here.distance_to(_alpha.global_position) < Units.m(LEAP_M):
		_let_go()
		_step_aside(here, _alpha.global_position, LEAP_M)
	elif _is_hurt():
		_let_go()
		_bot.steer(Vector2.ZERO)
		if frame % 20 == 0:
			Input.action_press(&"quick_heal")
	elif here.distance_to(lamp.global_position) > Units.m(0.7):
		_let_go()
		_go(frame, here, lamp.global_position)
	else:
		_let_go()
		_bot.steer(Vector2.ZERO)


func _is_struck_at(here: Vector2, mind: RoostAlphaBehaviour) -> bool:
	var is_near: bool = here.distance_to(_alpha.global_position) < Units.m(3.0)
	return is_near and not mind.is_special() and mind.seconds_to_blow() < PARRIES_BEFORE


func _use(frame: int, here: Vector2, lamp: RoostLight) -> void:
	_bot.aim_at(lamp.global_position)
	if lamp.is_lit():
		_let_go()
		_bot.steer(Vector2.ZERO)
	elif here.distance_to(lamp.global_position) < Units.m(0.8):
		_bot.steer(Vector2.ZERO)
		Input.action_press(&"interact")
	else:
		_go(frame, here, lamp.global_position)


func _strike(frame: int, here: Vector2, enemy: Infected) -> void:
	_bot.aim_at(enemy.global_position)
	if here.distance_to(enemy.global_position) > REACH:
		_go(frame, here, enemy.global_position)
		return
	_bot.steer(Vector2.ZERO)
	var stamina: float = MeterComponent.of(_bot.player, MeterComponent.STAMINA).value
	if _pause > 0 or stamina <= BREATH:
		return
	# Heavy blows are for somebody who cannot strike back.
	var is_helpless: bool = enemy == _alpha and enemy.state == Infected.State.STAGGER
	if is_helpless and stamina > HEAVY_BREATH:
		_pause = HEAVY_EVERY
		Input.action_press(&"attack_heavy")
	else:
		_pause = STRIKE_EVERY
		Input.action_press(&"attack_light")


## Away from it, but never into a corner: of all ways out it takes the one that leads farthest
## off, and of two like ones the one towards the next lamp.
func _step_aside(here: Vector2, from: Vector2, far_m: float = 2.6) -> void:
	if here.distance_to(from) > Units.m(far_m):
		_bot.steer(Vector2.ZERO)
		return
	var probe: TraversalProbe = TraversalProbe.new(_bot.player, 12.0)
	var level: Layers.Level = LevelBody.level_of(_bot.player)
	var lamp: Vector2 = _lamp(here).global_position
	var best: Vector2 = Vector2.ZERO
	var best_score: float = -INF
	for step: int in 16:
		var way: Vector2 = Vector2.from_angle(step * TAU / 16.0)
		var free: float = 0.0
		while free < 3.0 and probe.can_stand(here + way * Units.m(free + 0.5), level):
			free += 0.5
		var end: Vector2 = here + way * Units.m(free)
		# Brushing past it on the way out is no way out.
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(from, here, end)
		var score: float = Units.to_metres(end.distance_to(from))
		score += Units.to_metres(nearest.distance_to(from)) * 2.0
		score -= Units.to_metres(end.distance_to(lamp)) * 0.05
		if score > best_score:
			best = way
			best_score = score
	_bot.steer(best)


func _go(frame: int, here: Vector2, there: Vector2) -> void:
	if frame % 10 == 0 or _path.is_empty():
		_path = _bot.path_to(there)
	while not _path.is_empty() and here.distance_to(_path[0]) < Bot.CORNER_REACH:
		_path.remove_at(0)
	_bot.steer(here.direction_to(there if _path.is_empty() else _path[0]))


## The nearest one that shines or can be switched on, or else the one that is ready first.
func _lamp(here: Vector2) -> RoostLight:
	var best: RoostLight = null
	var best_score: float = INF
	for node: Node in _bot.tree.get_nodes_in_group(RoostLight.GROUP):
		var lamp: RoostLight = node as RoostLight
		var score: float = Units.to_metres(here.distance_to(lamp.global_position))
		score += lamp.rest_seconds * 5.0
		if score < best_score:
			best = lamp
			best_score = score
	return best


func _is_hurt() -> bool:
	var has_any: bool = InventoryComponent.of(_bot.player).count_of(&"item.bandage") > 0
	return has_any and HealthComponent.of(_bot.player).health < 70.0


func _let_go() -> void:
	Input.action_release(&"interact")


func _nearest_pest(here: Vector2) -> Infected:
	var best: Infected = null
	for child: Infected in RoostAlphaBehaviour.young_in(_bot.tree):
		var reach: float = PEST_REACH if best == null else here.distance_to(best.global_position)
		if child.state != Infected.State.DEAD and here.distance_to(child.global_position) < reach:
			best = child
	return best
