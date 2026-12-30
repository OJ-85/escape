class_name ForemanTactics
extends RefCounted
## Plays the fight the way the player should: open a valve, wait at the board until he comes to
## shut it, throw the switch of the torn cable beside him, and strike while his plate is cracked.
## Steps out of the ring when he slams. Once the plate is off, runs from him, well away from the
## burning gas, and strikes when he is out of breath.

const STRIKE_EVERY: int = 40
const REACH: float = 62.0
const PEST_REACH: float = 70.0
const BREATH: float = 25.0
const LINES: Array[StringName] = [&"north", &"south"]

var _bot: Bot = null
var _boss: Infected = null
var _pause: int = 0
var _path: PackedVector2Array = []


func _init(bot: Bot, boss: Infected) -> void:
	_bot = bot
	_boss = boss


func run(time_limit: float) -> void:
	for frame: int in roundi(time_limit * 60.0):
		if is_over():
			break
		await _answer_choice()
		_act(frame)
		await _bot.frames(1)
	_bot.steer(Vector2.ZERO)
	_bot.stop_aiming()
	for action: StringName in [&"attack_light", &"interact", &"quick_heal"]:
		Input.action_release(action)


func is_over() -> bool:
	return (
		not is_instance_valid(_boss)
		or _boss.state == Infected.State.DEAD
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
	var mind: ForemanBehaviour = _boss.behaviour as ForemanBehaviour
	var gap: float = here.distance_to(_boss.global_position)
	Input.action_release(&"sprint")
	var strikes: bool = _boss.state == Infected.State.ATTACK and not mind.is_open()
	var pest: Infected = _nearest_pest(here)
	var arc: IndustrialSwitch = _live_arc()
	if mind.is_bare():
		_outlast(frame, here, gap, mind.is_open() and mind.is_cracked())
	elif mind.is_cracked() and arc != null and here.distance_to(arc.global_position) < REACH:
		# Or the next blast hits both.
		_use(frame, here, arc)
	elif mind.is_cracked() and not strikes:
		_strike(frame, here, _boss)
	elif gap < Units.m(4.6):
		_flee(here)
	elif pest != null:
		_strike(frame, here, pest)
	elif _is_hurt() and gap > Units.m(7.0):
		_let_go()
		_bot.steer(Vector2.ZERO)
		if frame % 20 == 0:
			Input.action_press(&"quick_heal")
	else:
		_set_the_trap(frame, here)


func _outlast(frame: int, here: Vector2, gap: float, is_spent: bool) -> void:
	_let_go()
	if is_spent and _fire_gap(_boss.global_position) > 0.0:
		_strike(frame, here, _boss)
		return
	var best: Vector2 = here
	var best_score: float = -INF
	for step: int in 12:
		var place: Vector2 = here + Vector2.from_angle(TAU * step / 12.0) * Units.m(4.0)
		var path: PackedVector2Array = _bot.path_to(place)
		if path.size() < 2 or _is_shut(path):
			continue
		var score: float = minf(_gap(path[-1]), Units.m(6.0))
		score += 0.5 * _gap(here.move_toward(path[1], Units.m(1.0)))
		score += 3.0 * minf(_fire_gap(path[-1]), 0.0)
		if score > best_score:
			best_score = score
			best = path[1]
	if gap < Units.m(5.0):
		Input.action_press(&"sprint")
	_bot.steer(here.direction_to(best))


## How far a place is from the nearest blast there may be. Below 0 is inside.
func _fire_gap(place: Vector2) -> float:
	var nearest: float = INF
	for line: StringName in LINES:
		var leak: IndustrialLeak = _leak(line)
		if leak.plant.is_open(line):
			nearest = minf(nearest, place.distance_to(leak.global_position))
	return nearest - Units.m(5.0)


## One line at a time: the open one, or else the one that is further from him.
func _set_the_trap(frame: int, here: Vector2) -> void:
	var line: StringName = _bait()
	var leak: IndustrialLeak = _leak(line)
	var circuit: StringName = StringName("arc_" + line)
	var is_live: bool = leak.plant.is_live(circuit)
	var switch: IndustrialSwitch = _switch(circuit)
	if not leak.plant.is_open(line):
		if is_live:
			_use(frame, here, switch)
		else:
			_use(frame, here, _valve(line))
		return
	var is_caught: bool = leak.reaches(_boss.global_position, Layers.Level.BELOW, 1.0)
	if is_caught and not is_live:
		_use(frame, here, switch)
	elif here.distance_to(switch.global_position) > Units.m(1.0):
		_let_go()
		_go(frame, here, switch.global_position)
	else:
		_let_go()
		_bot.steer(Vector2.ZERO)


func _live_arc() -> IndustrialSwitch:
	for line: StringName in LINES:
		var circuit: StringName = StringName("arc_" + line)
		if _leak(line).plant.is_live(circuit):
			return _switch(circuit)
	return null


func _bait() -> StringName:
	var best: StringName = LINES[0]
	for line: StringName in LINES:
		var leak: IndustrialLeak = _leak(line)
		if leak.plant.is_open(line) or leak.plant.is_live(StringName("arc_" + line)):
			return line
		if _gap(leak.global_position) > _gap(_leak(best).global_position):
			best = line
	return best


func _use(frame: int, here: Vector2, thing: Node2D) -> void:
	var target: Interactable = Interactor.of(_bot.player).target
	if is_instance_valid(target) and Components.entity_of(target) == thing:
		_bot.steer(Vector2.ZERO)
		Input.action_press(&"interact")
		return
	_let_go()
	_bot.aim_at(thing.global_position)
	_go(frame, here, thing.global_position)


func _strike(frame: int, here: Vector2, enemy: Infected) -> void:
	_let_go()
	_bot.aim_at(enemy.global_position)
	if here.distance_to(enemy.global_position) > REACH:
		_go(frame, here, enemy.global_position)
		return
	_bot.steer(Vector2.ZERO)
	var stamina: float = MeterComponent.of(_bot.player, MeterComponent.STAMINA).value
	if _pause <= 0 and stamina > BREATH:
		_pause = STRIKE_EVERY
		Input.action_press(&"attack_light")


## Around him and on to the next valve or switch. Walls count, so it does not back into a corner.
func _flee(here: Vector2) -> void:
	_let_go()
	var line: StringName = _bait()
	var goal: Vector2 = _valve(line).global_position
	if _leak(line).plant.is_open(line):
		goal = _switch(StringName("arc_" + line)).global_position
	var best: Vector2 = here
	var best_gap: float = -INF
	for step: int in 12:
		var place: Vector2 = here + Vector2.from_angle(TAU * step / 12.0) * Units.m(4.0)
		var path: PackedVector2Array = _bot.path_to(place)
		if path.size() < 2 or _is_shut(path):
			continue
		# Far enough is enough. What counts then is to get nearer to the next trap.
		var gap: float = minf(_gap(path[-1]), Units.m(6.0))
		gap += 2.0 * _gap(here.move_toward(path[1], Units.m(1.0)))
		gap -= 0.7 * path[-1].distance_to(goal)
		if gap > best_gap:
			best_gap = gap
			best = path[1]
	_bot.steer(here.direction_to(best))


func _go(frame: int, here: Vector2, there: Vector2) -> void:
	if frame % 10 == 0 or _path.is_empty():
		_path = _bot.path_to(there)
	while not _path.is_empty() and here.distance_to(_path[0]) < Bot.CORNER_REACH:
		_path.remove_at(0)
	_bot.steer(here.direction_to(there if _path.is_empty() else _path[0]))


## Paths lead through shut doors, and whoever flees has no time to open one.
func _is_shut(path: PackedVector2Array) -> bool:
	var space: PhysicsDirectSpaceState2D = _boss.get_world_2d().direct_space_state
	var mask: int = Layers.bit(Layers.Category.SOLID, Layers.Level.BELOW)
	for index: int in path.size() - 1:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			path[index], path[index + 1], mask
		)
		if not space.intersect_ray(query).is_empty():
			return true
	return false


func _gap(place: Vector2) -> float:
	return _boss.global_position.distance_to(place)


func _is_hurt() -> bool:
	var has_any: bool = InventoryComponent.of(_bot.player).count_of(&"item.bandage") > 0
	return has_any and HealthComponent.of(_bot.player).health < 60.0


func _let_go() -> void:
	Input.action_release(&"interact")


func _leak(line: StringName) -> IndustrialLeak:
	for node: Node in _bot.tree.get_nodes_in_group(IndustrialLeak.GROUP):
		if (node as IndustrialLeak).line == line:
			return node as IndustrialLeak
	return null


func _valve(line: StringName) -> IndustrialValve:
	for node: Node in _bot.tree.get_nodes_in_group(Groups.ENTITY):
		if node is IndustrialValve and (node as IndustrialValve).line == line:
			return node as IndustrialValve
	return null


func _switch(circuit: StringName) -> IndustrialSwitch:
	for node: Node in _bot.tree.get_nodes_in_group(Groups.ENTITY):
		if node is IndustrialSwitch and (node as IndustrialSwitch).circuit == circuit:
			return node as IndustrialSwitch
	return null


func _nearest_pest(here: Vector2) -> Infected:
	for node: Node in _bot.tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected == _boss or infected.state == Infected.State.DORMANT:
			continue
		if here.distance_to(infected.global_position) < PEST_REACH:
			return infected
	return null
