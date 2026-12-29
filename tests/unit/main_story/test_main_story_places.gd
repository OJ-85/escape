extends GutTest
## Every region that is in the game has the places and people that the story waits for, in
## locations that no layout leaves out. Regions that do not exist yet are passed over.

const NEEDS: Dictionary[StringName, Array] = {
	&"region.brennock":
	[
		"brennock.terminal.hall",
		"brennock.crash.recorder",
		"brennock.tunnel.switch",
		"npc.main.osei",
		"npc.main.tran",
		"npc.main.sayre",
	],
	&"region.stacks":
	[
		"stacks.dock.hall",
		"stacks.campus.archive",
		"stacks.campus.lab",
		"stacks.yard.fuel",
		"stacks.crossing.gate",
		"npc.main.brandt",
		"npc.main.kowal",
	],
	&"region.coldwater":
	[
		"coldwater.solvay.notes",
		"coldwater.crossing.gate",
		"npc.main.lindqvist",
		"npc.main.aurel",
		"npc.main.solvay",
	],
	&"region.buffer": ["buffer.relay.beacon", "npc.main.hale", "npc.main.reyes", "npc.main.wren"],
}


func test_shipped_regions_have_what_the_story_needs() -> void:
	for region_id: StringName in NEEDS:
		if Content.registry(&"regions").has(region_id):
			_check_region(RegionDef.find(region_id))
	assert_eq(NEEDS.size(), 4)


func _check_region(def: RegionDef) -> void:
	var found: Dictionary[String, bool] = {}
	for landmark: Dictionary in def.landmarks:
		_read(landmark["location"] as String, found)
	for crossing: Dictionary in def.crossings:
		_read(crossing["location"] as String, found)
	for need: String in NEEDS[def.id]:
		assert_true(found.has(need), "%s has %s in a landmark" % [def.id, need])
	assert_true(found.has("npc.act1.wren"), "%s has a radio that reaches Wren" % def.id)


func _read(location_id: String, found: Dictionary[String, bool]) -> void:
	var parts: PackedStringArray = location_id.split(".")
	var path: String = "res://content/locations/%s/%s.tscn" % [parts[1], parts[2]]
	var location: MapLocation = (load(path) as PackedScene).instantiate() as MapLocation
	for marker: MapMarker in location.markers(StorySpot.MARKER):
		found[marker.text("id")] = true
		found[marker.text("radio", "none")] = true
	for marker: MapMarker in location.markers(NpcSystem.SPAWN):
		found[marker.text("npc", "none")] = true
	location.free()
