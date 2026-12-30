class_name DenMotherTactics
extends RefCounted
## Plays the fight the way the player should: throw a breaker, strike while the light is on her
## and she is dazed or spent, step aside when she strikes or charges, and move to the next
## breaker when it goes dark. Once the wiring is gone, waits with a wall behind and lets her charge.

const STRIKE_EVERY: int = 40
const REACH: float = 58.0
## A husk this near has to be dealt with first.
const PEST_REACH: float = 70.0
const BREATH: float = 25.0
## How far her wind-up is when it is time to step aside.
const DODGE_AT: float = 0.6

var _bot: Bot = null
var _den: DenSystem = null
var _mother: Infected = null
var _pause: int = 0
var _path: PackedVector2Array = []
var _spot: Vector2 = Vector2.INF
## Which way it steps out of the charge that is coming.
var _side: Vector2 = Vector2.ZERO
## The wall of the gym. Behind it are small rooms with no second way out.
var _west: float = 0.0


func _init(bot: Bot, den: DenSystem, mother: Infected) -> void:
	_bot = bot
	_den = den
	_mother = mother
	var gym: MapLocation = bot.tree.get_first_node_in_group(MapLocation.GROUP) as MapLocation
	_west = gym.cell_to_world(Vector2i(6, 0)).x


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
	Input.action_release(&"interact")


func is_over() -> bool:
	return (
		not is_instance_valid(_mother)
		or _mother.state == Infected.State.DEAD
		or HealthComponent.of(_bot.player).is_dead()
	)


## Foul air and bites can bring up the choice of a mutation, which pauses the game.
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
	_pause -= 1
	var here: Vector2 = _bot.player.global_position
	var mind: DenMotherBehaviour = _mother.behaviour as DenMotherBehaviour
	var away: Vector2 = _mother.global_position.direction_to(here)
	var is_near: bool = here.distance_to(_mother.global_position) < Units.m(3.5)
	var strikes: bool = _mother.state == Infected.State.ATTACK and not mind.is_open()
	Input.action_release(&"sprint")
	if strikes and (mind.is_special() or is_near):
		_let_go()
		if mind.is_special():
			# She turns with her prey almost to the end, so a step too early is wasted.
			var share: float = mind.special_share()
			if share > 0.0 and share < DODGE_AT:
				_bot.steer(Vector2.ZERO)
				Input.action_release(&"sprint")
				return
		Input.action_press(&"sprint")
		# A charge goes straight, so the way out is to the side.
		var places: Array[Vector2] = _ring(here)
		if mind.is_special():
			# To one side and on, because turning back leads into her.
			if _side == Vector2.ZERO:
				_side = away.orthogonal() * Units.m(3.0)
				if _bot.path_to(here + _side).size() < 2 or _is_shut(_bot.path_to(here + _side)):
					_side = -_side
			places = [here + _side]
		_flee(here, places)
		return
	_side = Vector2.ZERO
	var pest: Infected = _nearest_pest(here)
	var is_chance: bool = mind.is_soft() and mind.is_open()
	if pest != null and not is_chance and _gap(here) > Units.m(2.6):
		_let_go()
		_strike(frame, here, pest)
	elif is_chance:
		_let_go()
		_strike(frame, here, _mother)
	elif is_near:
		_let_go()
		_flee(here, _ring(here))
	elif _is_hurt() and _gap(here) > Units.m(7.0) and pest == null:
		_let_go()
		_bot.steer(Vector2.ZERO)
		if frame % 20 == 0:
			Input.action_press(&"quick_heal")
	elif mind.is_dark():
		_wait_at_a_wall(frame, here)
	else:
		_seek_light(frame, here)


func _strike(frame: int, here: Vector2, enemy: Infected) -> void:
	_bot.aim_at(enemy.global_position)
	var stamina: float = MeterComponent.of(_bot.player, MeterComponent.STAMINA).value
	if here.distance_to(enemy.global_position) > REACH:
		_go(frame, here, enemy.global_position)
		return
	_bot.steer(Vector2.ZERO)
	if _pause <= 0 and stamina > BREATH:
		_pause = STRIKE_EVERY
		Input.action_press(&"attack_light")


func _seek_light(frame: int, here: Vector2) -> void:
	var breaker: DenBreaker = _next_breaker(here)
	if breaker == null:
		_let_go()
		_bot.steer(Vector2.ZERO)
		return
	var target: Interactable = Interactor.of(_bot.player).target
	if is_instance_valid(target) and Components.entity_of(target) == breaker:
		_bot.steer(Vector2.ZERO)
		Input.action_press(&"interact")
		return
	_let_go()
	_bot.aim_at(breaker.global_position)
	_go(frame, here, breaker.global_position)


## Far enough from her for a charge, and with something solid close behind.
func _wait_at_a_wall(frame: int, here: Vector2) -> void:
	_let_go()
	if _mother.state == Infected.State.IDLE or _mother.state == Infected.State.INVESTIGATE:
		# Silence loses her, so go near enough to be heard.
		_go(frame, here, _mother.global_position)
		return
	if frame % 30 == 0 or _spot == Vector2.INF:
		_spot = _wall_spot(here)
	if here.distance_to(_spot) > Units.m(0.7):
		_go(frame, here, _spot)
	else:
		_bot.steer(Vector2.ZERO)


func _wall_spot(here: Vector2) -> Vector2:
	var best: Vector2 = here
	var best_score: float = INF
	for place: Vector2 in _ring(here) + ([here] as Array[Vector2]):
		var path: PackedVector2Array = _bot.path_to(place)
		var end: Vector2 = path[-1] if not path.is_empty() else here
		var way: Vector2 = _mother.global_position.direction_to(end)
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			end,
			end + way * Units.m(8.0),
			Layers.mask([Layers.Category.SOLID, Layers.Category.LOW], Layers.Level.BELOW)
		)
		var space: PhysicsDirectSpaceState2D = _mother.get_world_2d().direct_space_state
		var wall: Dictionary = space.intersect_ray(query)
		var behind: float = Units.m(8.0)
		if not wall.is_empty():
			behind = end.distance_to(wall["position"] as Vector2)
		var score: float = behind + 1.5 * absf(_gap(end) - Units.m(6.5))
		score += 0.3 * here.distance_to(end)
		if score < best_score:
			best_score = score
			best = end
	return best


## To the one of these places that ends up furthest from her.
## Walls count, so it does not back into a corner.
func _flee(here: Vector2, places: Array[Vector2]) -> void:
	var best: Vector2 = here
	var best_gap: float = -INF
	var breaker: DenBreaker = _next_breaker(here)
	for place: Vector2 in places:
		var path: PackedVector2Array = _bot.path_to(place)
		if path.size() < 2 or _is_shut(path) or path[-1].x < _west:
			continue
		var on_the_way: Vector2 = here.move_toward(path[1], Units.m(1.0))
		# Far enough is enough. What counts then is to get nearer to the next light.
		var gap: float = minf(_gap(path[-1]), Units.m(6.0)) + 2.0 * _gap(on_the_way)
		if breaker != null:
			gap -= path[-1].distance_to(breaker.global_position) * 0.7
		if gap > best_gap:
			best_gap = gap
			best = path[1]
	_bot.steer(here.direction_to(best))


func _ring(here: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for step: int in 12:
		places.append(here + Vector2.from_angle(TAU * step / 12.0) * Units.m(4.0))
	return places


## Paths lead through shut doors, and whoever flees has no time to open one.
func _is_shut(path: PackedVector2Array) -> bool:
	var space: PhysicsDirectSpaceState2D = _mother.get_world_2d().direct_space_state
	var mask: int = Layers.bit(Layers.Category.SOLID, Layers.Level.BELOW)
	for index: int in path.size() - 1:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			path[index], path[index + 1], mask
		)
		if not space.intersect_ray(query).is_empty():
			return true
	return false


func _gap(place: Vector2) -> float:
	return _mother.global_position.distance_to(place)


## Whether it is time for a bandage, if there is one left.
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


## Of those that can be thrown, the one that is far from her and near the player.
func _next_breaker(here: Vector2) -> DenBreaker:
	var best: DenBreaker = null
	var best_score: float = INF
	for node: Node in _bot.tree.get_nodes_in_group(DenBreaker.GROUP):
		var breaker: DenBreaker = node as DenBreaker
		var at: Vector2 = breaker.global_position
		var score: float = here.distance_to(at) - 0.5 * _mother.global_position.distance_to(at)
		if _den.power.is_ready(breaker.circuit) and score < best_score:
			best = breaker
			best_score = score
	return best


func _nearest_pest(here: Vector2) -> Infected:
	var best: Infected = null
	for node: Node in _bot.tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected == _mother or infected.state == Infected.State.DORMANT:
			continue
		var reach: float = PEST_REACH if best == null else here.distance_to(best.global_position)
		if here.distance_to(infected.global_position) < reach:
			best = infected
	return best
