class_name MilitaryPatrols
extends Node
## Sends a drone over the player now and then in the regions listed in the tuning, more often at
## night. It comes from out of sight, flies past near the player and leaves on the other side.

const DRONE: StringName = &"enemy.fca_drone"
const STREET: Layers.Level = Layers.Level.STREET

var drones: Array[HumanUnit] = []

var _until_next: float = 0.0
var _tuning: TuningTable = Content.tuning(&"military")


func _ready() -> void:
	_until_next = _tuning.number("patrol.first_s")


func _physics_process(delta: float) -> void:
	_send_home()
	var region: RegionService = RegionService.current()
	if region == null or not String(region.region_id) in _tuning.table("patrol.regions"):
		return
	_until_next -= delta
	if _until_next > 0.0:
		return
	_until_next = _tuning.number("patrol.night_s" if GameClock.is_night() else "patrol.day_s")
	send()


## Null when there is nobody to look for, or no room to come from.
func send() -> HumanUnit:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var system: HumanSystem = HumanSystem.current(get_tree())
	if player == null or system == null or not _is_wanted(player):
		return null
	var random: RandomNumberGenerator = Rng.stream(&"patrols")
	var reach: float = Units.m(_tuning.number("patrol.from_m"))
	var turn: float = random.randf() * TAU
	for index: int in 8:
		var way: Vector2 = Vector2.from_angle(turn + TAU * index / 8.0)
		var from: Vector2 = _open_ground(player.global_position + way * reach)
		if from.distance_to(player.global_position) < reach * 0.7:
			continue
		var past: Vector2 = way.orthogonal() * Units.m(_tuning.number("patrol.miss_m"))
		var drone: HumanUnit = system.spawn(DRONE, from, STREET)
		var over: Vector2 = _open_ground(player.global_position + past)
		drone.route = [from, over, _open_ground(player.global_position - way * reach)]
		drones.append(drone)
		return drone
	return null


func _is_wanted(player: Node2D) -> bool:
	if LevelBody.level_of(player) == Layers.Level.BELOW:
		return false
	var factions: Factions = Factions.current(get_tree())
	if factions != null and not factions.is_hostile(&"faction.fca"):
		return false
	return drones.size() < _tuning.integer("patrol.most")


## One that has lost the player and is far away is gone for good.
func _send_home() -> void:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	for drone: HumanUnit in drones.duplicate():
		if not is_instance_valid(drone) or drone.health.is_dead():
			drones.erase(drone)
			continue
		if player == null or not drone.is_calm():
			continue
		var gap: float = drone.global_position.distance_to(player.global_position)
		if gap > Units.m(_tuning.number("patrol.gone_m")):
			drone.saveable.mark_destroyed()
			drone.queue_free()
			drones.erase(drone)


func _open_ground(at: Vector2) -> Vector2:
	var map: RID = (get_parent() as Node).get_viewport().find_world_2d().navigation_map
	return NavigationServer2D.map_get_closest_point(map, at)
