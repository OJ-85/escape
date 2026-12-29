class_name MapMarker
extends RefCounted
## Something a blueprint places in a cell: a door, a container, a spawn, a light, a quest marker.

const LOCATION_PREFIX: String = "location."

## The type from the legend, such as &"spawn".
var type: StringName = &""
## The keys from the legend. `radius_m` and `chance` are numbers, `uv` and `powered` booleans,
## the rest text. Doors also have `axis`: "x" when the wall runs left to right, else "y".
var props: Dictionary = {}
var location: MapLocation = null
var level: Layers.Level = Layers.Level.STREET
var cell: Vector2i = Vector2i.ZERO
## Stable across releases as long as the thing keeps its cell.
var save_id: StringName = &""
## The walkable outline of a doorway, from the corner of the cell. Empty for everything else.
var way: PackedVector2Array = []


static func from_data(data: Dictionary, part: MapPart, owner: MapLocation) -> MapMarker:
	var marker: MapMarker = MapMarker.new()
	marker.type = data["type"]
	marker.props = data["props"]
	marker.cell = data["cell"]
	marker.way = data.get("way", PackedVector2Array())
	marker.level = part.level
	marker.location = owner
	marker.save_id = StringName(
		(
			"%s.%s.%d_%d"
			% [
				String(owner.location_id).trim_prefix(LOCATION_PREFIX),
				Layers.LEVEL_NAMES[part.level],
				marker.cell.x,
				marker.cell.y
			]
		)
	)
	return marker


## The centre of the cell in the world.
func global_position() -> Vector2:
	return location.cell_to_world(cell)


func text(key: String, default: String = "") -> String:
	return props.get(key, default) as String
