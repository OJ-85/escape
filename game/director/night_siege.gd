class_name NightSiege
extends RefCounted
## Gives orders to the infected of the night: search for the player, or break into the hideout
## the player is in. What they do when they see somebody is their own affair.
##
## A hideout is a Node2D in the group `night_home`. See docs/features/director.md.

const HOMES: StringName = &"night_home"

## The hideout under attack, or null.
var home: Node2D = null

var _tuning: TuningTable = Content.tuning(&"director")


## The hideout the player is in now, or null.
static func home_around(player: Node2D) -> Node2D:
	if player == null:
		return null
	for node: Node in player.get_tree().get_nodes_in_group(HOMES):
		var place: Node2D = node as Node2D
		if place != null and _covers(place, player.global_position):
			return place
	return null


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
	if home != null:
		entrances = entrances_of(home)
	for infected: Infected in all:
		if LevelBody.level_of(infected) != Layers.Level.STREET:
			continue
		if home != null and _breach(infected, entrances):
			continue
		if infected.state != Infected.State.IDLE:
			continue
		var goal: Vector2 = player.global_position
		var error: float = _tuning.number("orders.roam_error_m")
		if home != null:
			error = _tuning.number("orders.siege_error_m")
			if not entrances.is_empty() and strength_of(entrances[0]) > 0.0:
				goal = entrances[0].global_position
		var offset: Vector2 = Vector2.from_angle(random.randf() * TAU) * random.randf()
		infected.behaviour.investigate(goal + offset * Units.m(error))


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


static func _covers(place: Node2D, point: Vector2) -> bool:
	var radius: float = Content.tuning(&"director").number("home.radius_m")
	if place.has_method(&"night_home_radius_m"):
		radius = place.call(&"night_home_radius_m") as float
	return place.global_position.distance_to(point) <= Units.m(radius)
