class_name DeepChoirTactics
extends RefCounted
## Plays the fight the way the player should: throw a breaker, wait at the horn it feeds until the
## Deep Choir is near, sound it, strike while the song is broken, and stand behind stone when it
## draws breath.

const STRIKE_EVERY: int = 40
const HEAVY_EVERY: int = 74
const HEAVY_BREATH: float = 30.0
const REACH: float = 62.0
const PEST_REACH: float = 70.0
## A guard raised this long before its limbs land is a parry.
const PARRIES_BEFORE: float = 0.13
const GUARD_FRAMES: int = 16
const BREATH: float = 25.0
## Nearer than the horn carries, so that it is not wasted.
const HORN_M: float = 6.5

var _bot: Bot = null
var _den: DenSystem = null
var _choir: Infected = null
var _pause: int = 0
## Frames for which the guard stays up, because a lunge takes a moment to arrive.
var _guard: int = 0
var _path: PackedVector2Array = []


func _init(bot: Bot, den: DenSystem, choir: Infected) -> void:
	_bot = bot
	_den = den
	_choir = choir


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
		not is_instance_valid(_choir)
		or _choir.state == Infected.State.DEAD
		or HealthComponent.of(_bot.player).is_dead()
	)


## The song can bring up the choice of a mutation, which pauses the game.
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
	var mind: DeepChoirBehaviour = _choir.behaviour as DeepChoirBehaviour
	var gap: float = here.distance_to(_choir.global_position)
	var pest: Infected = _nearest_pest(here)
	var strikes_soon: bool = mind.seconds_to_blow() < PARRIES_BEFORE and not mind.is_special()
	if strikes_soon and gap < Units.m(3.5) and _guard <= 0:
		_guard = GUARD_FRAMES
	if _guard > 0:
		_let_go()
		_bot.aim_at(_choir.global_position)
		_bot.steer(Vector2.ZERO)
		Input.action_press(&"block")
	elif mind.is_special() and mind.is_singing():
		_let_go()
		_take_cover(frame, here, mind)
	elif not mind.is_singing():
		_let_go()
		var is_striking: bool = _choir.state == Infected.State.ATTACK
		if is_striking and gap < Units.m(3.2):
			_flee(here)
		else:
			_strike(frame, here, _choir)
	elif gap < Units.m(3.4):
		var horn: MineHorn = _live_horn()
		if horn != null and here.distance_to(horn.global_position) < Units.m(1.2):
			_use(frame, here, horn)
		else:
			_let_go()
			_flee(here)
	elif pest != null:
		_let_go()
		_strike(frame, here, pest)
	elif _is_hurt() and gap > Units.m(7.0):
		_let_go()
		_bot.steer(Vector2.ZERO)
		if frame % 20 == 0:
			Input.action_press(&"quick_heal")
	else:
		_work(frame, here)


func _work(frame: int, here: Vector2) -> void:
	var horn: MineHorn = _live_horn()
	if horn == null:
		var breaker: DenBreaker = _next_breaker(here)
		if breaker == null:
			_let_go()
			_flee(here)
		else:
			_use(frame, here, breaker)
		return
	var is_near: bool = horn.global_position.distance_to(_choir.global_position) < Units.m(HORN_M)
	if is_near or here.distance_to(horn.global_position) > Units.m(1.0):
		_use(frame, here, horn, is_near)
	else:
		_let_go()
		_bot.steer(Vector2.ZERO)


func _use(frame: int, here: Vector2, thing: Node2D, presses: bool = true) -> void:
	var target: Interactable = Interactor.of(_bot.player).target
	if is_instance_valid(target) and Components.entity_of(target) == thing:
		_bot.steer(Vector2.ZERO)
		if presses:
			Input.action_press(&"interact")
		return
	_let_go()
	_bot.aim_at(thing.global_position)
	_go(frame, here, thing.global_position)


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
	var is_helpless: bool = enemy == _choir and enemy.state == Infected.State.STAGGER
	if is_helpless and stamina > HEAVY_BREATH:
		_pause = HEAVY_EVERY
		Input.action_press(&"attack_heavy")
	else:
		_pause = STRIKE_EVERY
		Input.action_press(&"attack_light")


## To the nearest place that its voice does not reach.
func _take_cover(frame: int, here: Vector2, mind: DeepChoirBehaviour) -> void:
	var reach_m: float = _choir.def.param("ring_reach_m")
	if not mind.reaches(here, reach_m):
		_bot.steer(Vector2.ZERO)
		return
	var best: Vector2 = here
	var best_way: float = INF
	for distance_m: float in [1.5, 3.0, 4.5, 6.0]:
		for place: Vector2 in _ring(here, distance_m):
			if mind.reaches(place, reach_m):
				continue
			var path: PackedVector2Array = _bot.path_to(place)
			if path.size() < 2 or path[-1].distance_to(place) > Units.m(0.5):
				continue
			if here.distance_to(place) < best_way:
				best_way = here.distance_to(place)
				best = place
	if best == here:
		_flee(here)
	else:
		_path = []
		_go(frame, here, best)


## Away from it, but where walls leave room to go on.
func _flee(here: Vector2) -> void:
	var best: Vector2 = here
	var best_score: float = -INF
	var breaker: DenBreaker = _next_breaker(here)
	for place: Vector2 in _ring(here, 4.0):
		var path: PackedVector2Array = _bot.path_to(place)
		if path.size() < 2:
			continue
		var on_the_way: Vector2 = here.move_toward(path[1], Units.m(1.0))
		var score: float = minf(_gap(path[-1]), Units.m(6.0)) + 2.0 * _gap(on_the_way)
		if breaker != null:
			score -= path[-1].distance_to(breaker.global_position) * 0.7
		if score > best_score:
			best_score = score
			best = path[1]
	_bot.steer(here.direction_to(best))


func _ring(here: Vector2, distance_m: float) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for step: int in 12:
		places.append(here + Vector2.from_angle(TAU * step / 12.0) * Units.m(distance_m))
	return places


func _gap(place: Vector2) -> float:
	return _choir.global_position.distance_to(place)


func _is_hurt() -> bool:
	var has_any: bool = InventoryComponent.of(_bot.player).count_of(&"item.bandage") > 0
	return has_any and HealthComponent.of(_bot.player).health < 60.0


func _let_go() -> void:
	Input.action_release(&"interact")


func _go(frame: int, here: Vector2, there: Vector2) -> void:
	if frame % 10 == 0 or _path.is_empty():
		_path = _bot.path_to(there)
	while not _path.is_empty() and here.distance_to(_path[0]) < Bot.CORNER_REACH:
		_path.remove_at(0)
	_bot.steer(here.direction_to(there if _path.is_empty() else _path[0]))


func _live_horn() -> MineHorn:
	for node: Node in _bot.tree.get_nodes_in_group(MineHorn.GROUP):
		if (node as MineHorn).is_ready():
			return node as MineHorn
	return null


## Of those that can be thrown, the one that is far from it and near the player.
func _next_breaker(here: Vector2) -> DenBreaker:
	var best: DenBreaker = null
	var best_score: float = INF
	for node: Node in _bot.tree.get_nodes_in_group(DenBreaker.GROUP):
		var breaker: DenBreaker = node as DenBreaker
		var score: float = (
			here.distance_to(breaker.global_position) - 0.5 * _gap(breaker.global_position)
		)
		if _den.power.is_ready(breaker.circuit) and score < best_score:
			best = breaker
			best_score = score
	return best


func _nearest_pest(here: Vector2) -> Infected:
	var best: Infected = null
	for node: Node in _bot.tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected == _choir or infected.state == Infected.State.DORMANT:
			continue
		var reach: float = PEST_REACH if best == null else here.distance_to(best.global_position)
		if here.distance_to(infected.global_position) < reach:
			best = infected
	return best
