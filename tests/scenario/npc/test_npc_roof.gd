extends ScenarioTest
## A region has ground of its own under its places, and that ground has no roofs. People on the
## roof of a place still have to be there.

const MAE: StringName = &"npc.samples.mae"
const TOWER: StringName = &"location.millrace.water_tower"


func test_people_can_live_on_a_roof_in_a_region() -> void:
	await open_sandbox("millrace")
	HealthComponent.of(sandbox.player).invulnerable = true
	var top: MapMarker = _top_of_the_tower()
	assert_eq(top.level, Layers.Level.ROOF)
	var people: NpcSystem = NpcSystem.current(get_tree())
	people.add(MAE, StorySpot.at(top.global_position(), top.level))
	people.update()
	assert_null(people.find(MAE), "that part of the map is not loaded yet")
	WorldStreamer.current(get_tree()).load_now(top.global_position())
	people.update()
	assert_not_null(people.find(MAE))


func _top_of_the_tower() -> MapMarker:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id == TOWER:
			for marker: MapMarker in location.markers(StorySpot.MARKER):
				if marker.text("id") == "millrace.tower.top":
					return marker
	return null
