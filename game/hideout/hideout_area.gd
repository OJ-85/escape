class_name HideoutArea
extends RefCounted
## The building around a `hideout` marker, in cells of its location. Everything a blueprint
## places in that location belongs to this hideout, because a location has one at most.

const TYPE: StringName = &"hideout"

var id: StringName = &""
var location: MapLocation = null
var level: Layers.Level = Layers.Level.STREET
## The inside of the building, with its inner walls and without the outer ones.
var cells: Rect2i = Rect2i()


static func id_for(location_of: MapLocation) -> StringName:
	var place: String = String(location_of.location_id).trim_prefix(MapMarker.LOCATION_PREFIX)
	return StringName("hideout." + place)


## The hideout of a location, or null when it has none.
static func in_location(location_of: MapLocation) -> HideoutArea:
	var markers: Array[MapMarker] = location_of.markers(TYPE)
	return of_marker(markers[0]) if not markers.is_empty() else null


static func of_marker(marker: MapMarker) -> HideoutArea:
	var area: HideoutArea = HideoutArea.new()
	area.id = id_for(marker.location)
	area.location = marker.location
	area.level = marker.level
	var corner: Vector2i = marker.cell - _pair(marker.text("offset", "0x0"))
	area.cells = Rect2i(corner, _pair(marker.text("size", "1x1")))
	return area


func world_rect() -> Rect2:
	var start: Vector2 = location.global_position + Vector2(cells.position) * Units.PER_METRE
	return Rect2(start, Vector2(cells.size) * Units.PER_METRE)


func is_inside(marker: MapMarker) -> bool:
	return marker.level == level and cells.has_point(marker.cell)


## Whether a door or window in this cell leads outside.
func is_entrance(marker: MapMarker) -> bool:
	return (
		marker.level == level
		and not cells.has_point(marker.cell)
		and cells.grow(1).has_point(marker.cell)
	)


## Whether the wall around this entrance runs up and down.
func is_upright(marker: MapMarker) -> bool:
	return marker.cell.x < cells.position.x or marker.cell.x >= cells.end.x


static func _pair(text: String) -> Vector2i:
	return Vector2i(text.get_slice("x", 0).to_int(), text.get_slice("x", 1).to_int())
