class_name RegionBuilder
extends RefCounted
## Puts a planned region into the world: the ground and every location, as MapLocations. These
## are only data. WorldStreamer builds the chunks near the player.


## Adds everything below `parent`, which must not be moved or turned.
static func build(fill: RegionFill, parent: Node2D) -> void:
	# The ground is first, so the location the player stands in wins over it.
	parent.add_child(RegionGround.build(fill))
	for place: RegionPlace in fill.plan.places:
		var location: MapLocation = (
			RegionPlaceInfo.load_scene(place.location_id).instantiate() as MapLocation
		)
		location.position = (fill.plan.def.corner() + Vector2(place.cell) * Units.PER_METRE)
		parent.add_child(location)
