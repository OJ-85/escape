extends QuestObjective
## Get to a place, or into a location.

## Kept once found, because finding a place means going through every map.
var _spot: StorySpot = null


func refresh() -> void:
	var walker: Node2D = player()
	if walker == null or count >= needed:
		return
	if data.has("location"):
		for node: Node in tree().get_nodes_in_group(MapLocation.GROUP):
			var location: MapLocation = node as MapLocation
			if location.location_id == text("location"):
				if location.bounds().has_point(walker.global_position):
					set_count(needed)
		return
	if _spot == null:
		_spot = StorySpot.find(tree(), text("place"))
	if _spot == null or _spot.level != LevelBody.level_of(walker):
		return
	var usual: float = Content.tuning(&"quests").number("reach_radius_m")
	var radius: float = Units.m(data.get("radius_m", usual) as float)
	if walker.global_position.distance_to(_spot.position) <= radius:
		set_count(needed)
