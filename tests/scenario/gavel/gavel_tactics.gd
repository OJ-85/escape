class_name GavelTactics
extends RefCounted
## Plays the fight the way the player should: wait beside a mine, run when the ground is
## marked, and strike while Gavel lies on the ground.

const STRIKE_EVERY: int = 40
const REACH: float = 58.0
const BREATH: float = 25.0
## Beside the mine, so that Gavel falls on it, and not on top of it.
const BESIDE_M: float = 1.3

var falls_on_mines: int = 0

var _bot: Bot = null
var _gavel: Gavel = null
var _pause: int = 0
var _path: PackedVector2Array = []


func _init(bot: Bot, gavel: Gavel) -> void:
	_bot = bot
	_gavel = gavel
	gavel.fell.connect(func(on_mine: bool) -> void: falls_on_mines += 1 if on_mine else 0)


func run(time_limit: float) -> void:
	for frame: int in roundi(time_limit * 60.0):
		if is_over():
			break
		await _answer_choice()
		_act(frame)
		await _bot.frames(1)
	_bot.steer(Vector2.ZERO)
	_bot.stop_aiming()
	for action: StringName in [&"attack_light", &"sprint", &"quick_heal"]:
		Input.action_release(action)


func is_over() -> bool:
	return (
		not is_instance_valid(_gavel)
		or _gavel.health.is_dead()
		or HealthComponent.of(_bot.player).is_dead()
	)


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
	for action: StringName in [&"attack_light", &"sprint", &"quick_heal"]:
		Input.action_release(action)
	_pause -= 1
	var here: Vector2 = _bot.player.global_position
	if _gavel.act == Gavel.Act.MARK or _gavel.act == Gavel.Act.DIVE:
		if here.distance_to(_gavel.spot) < Units.m(5.0):
			_run_from(here, _gavel.spot)
		else:
			_bot.steer(Vector2.ZERO)
		return
	if _gavel.is_open():
		_strike(frame, here, _gavel)
		return
	if _is_hurt() and frame % 20 == 0:
		Input.action_press(&"quick_heal")
	var mine: MilitaryMine = _nearest_mine(here)
	if mine == null:
		_bot.steer(Vector2.ZERO)
		return
	var beside: Vector2 = mine.global_position + _way_out_of(mine, here) * Units.m(BESIDE_M)
	if here.distance_to(beside) < 24.0:
		# Never still, because a moving target is hard to hit.
		var side: Vector2 = mine.global_position.direction_to(here).orthogonal()
		_bot.steer(_clear_of_mines(here, side if frame % 60 < 30 else -side))
	else:
		_go(frame, here, beside)


func _run_from(here: Vector2, spot: Vector2) -> void:
	Input.action_press(&"sprint")
	var best: Vector2 = Vector2.RIGHT
	var best_score: float = -INF
	for step: int in 16:
		var way: Vector2 = Vector2.from_angle(TAU * step / 16.0)
		var there: Vector2 = here + way * Units.m(4.0)
		var score: float = there.distance_to(spot)
		if (_bot.player as CharacterBody2D).test_move(
			_bot.player.global_transform, way * Units.m(3.0)
		):
			score -= 400.0
		for mine: MilitaryMine in _mines():
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(
				mine.global_position, here, there
			)
			if near.distance_to(mine.global_position) < Units.m(1.0):
				score -= 200.0
		if score > best_score:
			best_score = score
			best = way
	_bot.steer(best)


func _strike(frame: int, here: Vector2, enemy: Node2D) -> void:
	_bot.aim_at(enemy.global_position)
	if here.distance_to(enemy.global_position) > REACH:
		_go(frame, here, enemy.global_position)
		return
	_bot.steer(Vector2.ZERO)
	var stamina: float = MeterComponent.of(_bot.player, MeterComponent.STAMINA).value
	if _pause <= 0 and stamina > BREATH:
		_pause = STRIKE_EVERY
		Input.action_press(&"attack_light")


func _go(frame: int, here: Vector2, there: Vector2) -> void:
	if frame % 10 == 0 or _path.is_empty():
		_path = _bot.path_to(there)
	while not _path.is_empty() and here.distance_to(_path[0]) < Bot.CORNER_REACH:
		_path.remove_at(0)
	var way: Vector2 = here.direction_to(there if _path.is_empty() else _path[0])
	_bot.steer(_clear_of_mines(here, way))


## The side of a mine that looks away from the others around it, to have room to run.
func _way_out_of(mine: MilitaryMine, here: Vector2) -> Vector2:
	var way: Vector2 = Vector2.ZERO
	for other: MilitaryMine in _mines():
		var offset: Vector2 = mine.global_position - other.global_position
		if other != mine and offset.length() < Units.m(5.0):
			way += offset.normalized()
	return mine.global_position.direction_to(here) if way.is_zero_approx() else way.normalized()


## Around the mines that show, as a player would.
func _clear_of_mines(here: Vector2, way: Vector2) -> Vector2:
	for mine: MilitaryMine in _mines():
		var offset: Vector2 = here - mine.global_position
		if offset.length() < Units.m(1.2) and way.dot(offset) < 0.0:
			var side: Vector2 = offset.orthogonal().normalized()
			way = side if side.dot(way) >= 0.0 else -side
			way += offset.normalized() * 0.4
	return way.normalized()


func _is_hurt() -> bool:
	var has_any: bool = InventoryComponent.of(_bot.player).count_of(&"item.bandage") > 0
	return has_any and HealthComponent.of(_bot.player).health < 55.0


func _mines() -> Array[MilitaryMine]:
	var result: Array[MilitaryMine] = []
	for node: Node in _bot.tree.get_nodes_in_group(MilitaryMine.GROUP):
		if (node as MilitaryMine).state == MilitaryMine.State.BURIED:
			result.append(node as MilitaryMine)
	return result


func _nearest_mine(here: Vector2) -> MilitaryMine:
	var best: MilitaryMine = null
	for mine: MilitaryMine in _mines():
		if (
			best == null
			or (here.distance_to(mine.global_position) < here.distance_to(best.global_position))
		):
			best = mine
	return best
