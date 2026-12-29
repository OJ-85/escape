class_name StorySpot
extends RefCounted
## Where a named place is. Places are `marker` entries of a map, which are known even while
## their chunk is not loaded, or StoryPlace nodes in a scene without a map.

const MARKER: StringName = &"marker"

var position: Vector2 = Vector2.ZERO
var level: Layers.Level = Layers.Level.STREET


## The place with this ID, or null.
static func find(tree: SceneTree, place_id: StringName) -> StorySpot:
	for node: Node in tree.get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == place_id:
			return at(place.global_position, LevelBody.level_of(place))
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(MARKER):
			if marker.text("id") == String(place_id):
				return at(marker.global_position(), marker.level)
	return null


static func at(spot_position: Vector2, spot_level: Layers.Level) -> StorySpot:
	var spot: StorySpot = StorySpot.new()
	spot.position = spot_position
	spot.level = spot_level
	return spot
