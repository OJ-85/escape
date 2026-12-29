class_name NightSiege
extends RefCounted
## Gives orders to the infected of the night: search for the player, or break into the hideout
## the player is in. What they do when they see somebody is their own affair.
##
## A hideout is a Node2D in the group `night_home`. See docs/features/director.md.

const HOMES: StringName = &"night_home"

## The hideout under attack, or null.
var home: Node2D = null
## Whether those who can climb have found out that the player is on a roof.
var knows_roof: bool = false

var _tuning: TuningTable = Content.tuning(&"director")


## The hideout the player is in now, or null.
static func home_around(player: Node2D) -> Node2D:
	return home_at(player.get_tree(), player.global_position) if player != null else null


static func home_at(tree: SceneTree, point: Vector2) -> Node2D:
	for node: Node in tree.get_nodes_in_group(HOMES):
		var place: Node2D = node as Node2D
		if place != null and _covers(place, point):
			return place
	return null


## Whether something, such as a door, is a part of the building.
static func is_part_of(place: Node2D, point: Vector2) -> bool:
	if place.has_method(&"night_home_rect"):
		var walls: Rect2 = place.call(&"night_home_rect") as Rect2
		return walls.grow(Units.PER_METRE).has_point(point)
	return _covers(place, point)


## Everything in the building that is shut, entrances and inner doors alike.
static func shut_doors_of(place: Node2D) -> Array[MapDoor]:
	var result: Array[MapDoor] = []
	for node: Node in place.get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door != null and strength_of(door) > 0.0 and is_part_of(place, door.global_position):
			result.append(door)
	return result


static func id_of(place: Node2D) -> StringName:
	if place.has_method(&"night_home_id"):
		return place.call(&"night_home_id") as StringName
	return StringName(place.name)


## Doors and barricades from the weakest up. What stands open or is broken comes first.
static func entrances_of(place: Node2D) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if place.has_method(&"night_entrances"):
		result.assign(place.call(&"night_entrances") as Array)
	else:
		for node: Node in place.get_tree().get_nodes_in_group(Groups.ENTITY):
			if node is MapDoor and _covers(place, (node as MapDoor).global_position):
				result.append(node as Node2D)
	result.sort_custom(func(a: Node2D, b: Node2D) -> bool: return strength_of(a) < strength_of(b))
	return result


## Health left in what bars an entrance, 0 when anybody can walk in.
static func strength_of(entrance: Node2D) -> float:
	var door: MapDoor = entrance as MapDoor
	if door != null and (door.is_open or door.is_broken):
		return 0.0
	var health: HealthComponent = HealthComponent.of(entrance)
	return health.health if health != null else 0.0


## Sends everyone who has nothing to do on their way.
func command(all: Array[Infected], player: Node2D, random: RandomNumberGenerator) -> void:
	if not is_instance_valid(home):
		home = null
	var entrances: Array[Node2D] = []
	var shut: Array[MapDoor] = []
	var goal: Vector2 = player.global_position
	if home != null:
		entrances = entrances_of(home)
		shut = shut_doors_of(home)
		if not entrances.is_empty() and strength_of(entrances[0]) > 0.0:
			goal = entrances[0].global_position
		_send_through_windows(all, player)
	for infected: Infected in all:
		if NightIntruder.of(infected) != null or _change_level(infected, player):
			continue
		if LevelBody.level_of(infected) != Layers.Level.STREET:
			if infected.state == Infected.State.IDLE:
				if LevelBody.level_of(infected) == LevelBody.level_of(player):
					infected.behaviour.investigate(player.global_position)
			continue
		if home != null and (_breach(infected, entrances) or _go_on(infected, shut, goal)):
			continue
		if infected.state != Infected.State.IDLE:
			continue
		var error: float = _tuning.number("orders.roam_error_m")
		if home != null:
			error = _tuning.number("orders.siege_error_m")
		var offset: Vector2 = Vector2.from_angle(random.randf() * TAU) * random.randf()
		infected.behaviour.investigate(goal + offset * Units.m(error))


## Later nights do not wait at the doors: a few at a time take the bare window nearest to the
## player, one at each.
func _send_through_windows(all: Array[Infected], player: Node2D) -> void:
	if not home.has_method(&"night_windows") or not is_part_of(home, player.global_position):
		return
	if GameClock.day() < _tuning.integer("windows.from_day"):
		return
	var open: Array[MapWindow] = []
	open.assign(home.call(&"night_windows") as Array)
	var busy: int = 0
	for node: Node in home.get_tree().get_nodes_in_group(NightIntruder.GROUP):
		open.erase((node as NightIntruder).window)
		busy += 1
	var room: Rect2 = home.call(&"night_home_rect") as Rect2
	var here: Vector2 = player.global_position
	open.sort_custom(
		func(a: MapWindow, b: MapWindow) -> bool:
			return (
				a.global_position.distance_squared_to(here)
				< b.global_position.distance_squared_to(here)
			)
	)
	for infected: Infected in all:
		if open.is_empty() or busy >= _tuning.integer("windows.at_once"):
			return
		if NightIntruder.of(infected) != null or not _is_free_for_a_window(infected):
			continue
		NightIntruder.send(infected, open.pop_front() as MapWindow, room)
		busy += 1


## Whether it stands about outside and is one of those who climb.
func _is_free_for_a_window(infected: Infected) -> bool:
	if not (
		infected.state in [Infected.State.IDLE, Infected.State.INVESTIGATE, Infected.State.CHASE]
	):
		return false
	if LevelBody.level_of(infected) != Layers.Level.STREET or infected.has_hands_full:
		return false
	if not NightIntruder.is_one(infected) or is_part_of(home, infected.global_position):
		return false
	var reach: float = Units.m(_tuning.number("windows.notice_m"))
	return infected.global_position.distance_to(home.global_position) <= reach


## Sends one up to a player on a roof, or back down again. Nobody follows below the ground.
func _change_level(infected: Infected, player: Node2D) -> bool:
	var level: Layers.Level = LevelBody.level_of(player)
	if level == LevelBody.level_of(infected) or level == Layers.Level.BELOW:
		return false
	if level == Layers.Level.ROOF and not knows_roof:
		return false
	if not infected.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
		return false
	if not TraversalClimber.can_follow(infected, player):
		return false
	infected.perception.alert_to(player)
	infected.set_state(Infected.State.CHASE)
	return true


## Lets one that stands at a closed entrance beat on it. Returns whether it does.
func _breach(infected: Infected, entrances: Array[Node2D]) -> bool:
	if not infected.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
		return false
	var reach: float = Units.m(_tuning.number("orders.breach_reach_m"))
	for entrance: Node2D in entrances:
		if infected.global_position.distance_to(entrance.global_position) > reach:
			continue
		if strength_of(entrance) <= 0.0:
			return false
		infected.perception.alert_to(entrance)
		infected.set_state(Infected.State.CHASE)
		return true
	return false


## Lets one that stands at a shut door on its way beat on it, or it would wait there till dawn.
func _go_on(infected: Infected, shut: Array[MapDoor], goal: Vector2) -> bool:
	if not infected.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
		return false
	var reach: float = Units.m(_tuning.number("orders.breach_reach_m"))
	for door: MapDoor in shut:
		if infected.global_position.distance_to(door.global_position) > reach:
			continue
		if infected.behaviour.barrier_on_way(goal) != door:
			continue
		infected.perception.alert_to(door)
		infected.set_state(Infected.State.CHASE)
		return true
	return false


static func _covers(place: Node2D, point: Vector2) -> bool:
	var radius: float = Content.tuning(&"director").number("home.radius_m")
	if place.has_method(&"night_home_radius_m"):
		radius = place.call(&"night_home_radius_m") as float
	return place.global_position.distance_to(point) <= Units.m(radius)
