class_name SignalMast
extends Node2D
## The building of Channel 9 once it has power: a home for the night director, with boards at
## its outer doors. The infected come through the weakest door, then through whatever is shut on
## the way, and then for the transmitter.

const LOCATION: StringName = &"location.brennock.tv_mast"
const HOME_GROUP: StringName = &"night_home"
## The inside of the building, in cells of its map.
const INSIDE: Rect2i = Rect2i(4, 4, 34, 34)

var location: MapLocation = null
var area: HideoutArea = HideoutArea.new()

## Closed doors nearer than this to a path are in its way.
var _beside: float = Units.PER_METRE / 2.0


static func in_world(tree: SceneTree) -> MapLocation:
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == LOCATION:
			return node as MapLocation
	return null


static func create(at: MapLocation) -> SignalMast:
	var mast: SignalMast = SignalMast.new()
	mast.location = at
	mast.area.id = HideoutArea.id_for(at)
	mast.area.location = at
	mast.area.cells = INSIDE
	mast.name = "SignalMast"
	return mast


func _ready() -> void:
	global_position = area.world_rect().get_center()


## The generator, tank and loads of the building.
func home() -> HideoutState:
	return HideoutSystem.current(get_tree()).state_of(area.id)


## Makes the building the player's, without the board of a real hideout.
func open_up() -> void:
	var state: HideoutState = home()
	if not state.is_claimed:
		state.locate(area)
		state.is_claimed = true
		state.power.add_fuel(Content.tuning(&"signal").number("power.first_fuel_l"))
		state.power.switch(true)
	if not is_in_group(HOME_GROUP):
		add_to_group(HOME_GROUP)
	_fit_boards()


## Whether somebody there could still work the transmitter. The roof counts too.
func covers(at: Vector2) -> bool:
	var margin: float = Units.m(Content.tuning(&"signal").number("broadcast.margin_m"))
	return area.world_rect().grow(margin).has_point(at)


## Doors of the building that are loaded.
func doors() -> Array[MapDoor]:
	var result: Array[MapDoor] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door != null and door.marker != null and door.marker.location == location:
			result.append(door)
	return result


# --- What the night director asks


func night_home_id() -> StringName:
	return area.id


func night_home_radius_m() -> float:
	return Units.to_metres(area.world_rect().size.length() / 2.0)


## What the infected should break next. One goal at a time once they are inside.
func night_entrances() -> Array[Node2D]:
	var outer: Array[Node2D] = []
	var way_in: Node2D = null
	for door: MapDoor in doors():
		if area.is_entrance(door.marker):
			var entrance: Node2D = _bar_of(door)
			outer.append(entrance)
			if NightSiege.strength_of(entrance) <= 0.0:
				way_in = entrance
	var target: SignalTransmitter = SignalTransmitter.current(get_tree())
	if way_in == null or target == null or not target.is_wanted():
		return outer
	return [_next_on_the_way(way_in.global_position, target)]


## The infected walk as if doors were open. The director only lets them beat on the goal that it
## gave them, so without this, they would crowd at the next shut door on their way for good.
func beat_on_doors(attackers: Array[Infected]) -> void:
	var reach: float = Units.m(Content.tuning(&"director").number("orders.breach_reach_m"))
	var shut: Array[Node2D] = []
	for door: MapDoor in doors():
		var bar: Node2D = _bar_of(door)
		if NightSiege.strength_of(bar) > 0.0:
			shut.append(bar)
	for infected: Infected in attackers:
		if not infected.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
			continue
		if LevelBody.level_of(infected) != area.level:
			continue
		for bar: Node2D in shut:
			if infected.global_position.distance_to(bar.global_position) <= reach:
				infected.perception.alert_to(bar)
				infected.set_state(Infected.State.CHASE)
				break


## The first closed door between a way in and the transmitter, or the transmitter.
func _next_on_the_way(from: Vector2, target: SignalTransmitter) -> Node2D:
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		get_world_2d().navigation_map,
		from,
		target.global_position,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, area.level)
	)
	for index: int in path.size() - 1:
		for door: MapDoor in doors():
			if door.is_open or door.is_broken:
				continue
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(
				door.global_position, path[index], path[index + 1]
			)
			if near.distance_to(door.global_position) < _beside:
				return door
	return target


## The boards in front of a door, or the door itself.
func _bar_of(door: MapDoor) -> Node2D:
	for place: HideoutBarricade in HideoutSystem.current(get_tree()).barricades(area.id):
		if place.host == door and place.is_built:
			return place
	return door


## Parts of the map come and go, so this looks again every time.
func _fit_boards() -> void:
	var fitted: Array[MapThing] = []
	for place: HideoutBarricade in HideoutSystem.current(get_tree()).barricades(area.id):
		fitted.append(place.host)
	for door: MapDoor in doors():
		if area.is_entrance(door.marker) and not door in fitted:
			door.get_parent().add_child(HideoutBarricade.create(door, area))
