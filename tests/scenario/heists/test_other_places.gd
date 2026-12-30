extends RegionStoryTest
## The key items of the escape routes at their second places: they can be walked to and taken.


## The use of the thing at the second place, or null. The player is carried there.
func _spot(quest: StringName, objective: StringName) -> EncounterSpot:
	var data: Dictionary = {}
	for each: Dictionary in _quests.progress_of(quest).def.objectives(_quests.stage_of(quest)):
		if each["id"] == String(objective):
			data = each
	assert_eq(data.get("type"), "handle", "the second place is a cell")
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id != StringName(data["at"] as String):
			continue
		var cell: Vector2 = Vector2(data["column"] as float, data["row"] as float)
		var at: Vector2 = location.cell_to_world(Vector2i(cell))
		WorldStreamer.current(get_tree()).load_now(at)
		_bot.player.call(&"place", at + Vector2(0, Units.m(0.9)), Layers.Level.STREET)
		await _bot.seconds(0.8)
		await _bot.navigation_settled()
		assert_true(_is_reached(location, at), "%s can be walked to" % data["at"])
		for thing: Node in location.find_children("*", "EncounterSpot", true, false):
			var spot: EncounterSpot = thing as EncounterSpot
			if spot.global_position.distance_to(at) < 1.0:
				return spot
	return null


func _is_reached(location: MapLocation, at: Vector2) -> bool:
	for marker: MapMarker in location.markers(&"exit"):
		var way: PackedVector2Array = NavigationServer2D.map_get_path(
			_bot.player.get_world_2d().navigation_map,
			marker.global_position(),
			at,
			true,
			Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.STREET)
		)
		if not way.is_empty() and way[-1].distance_to(at) < Units.m(0.8):
			return true
	return false


func _take(
	region: StringName, quest: StringName, before: Array[StringName], objective: StringName
) -> void:
	QuestDef.fixed_place = 1
	await _open(region)
	_quests.start(quest, true)
	for id: StringName in before:
		_quests.finish_objective(quest, id)
	await _bot.seconds(0.4)
	await _say([])
	var spot: EncounterSpot = await _spot(quest, objective)
	assert_not_null(spot, "%s has something to take" % quest)
	if spot == null:
		return
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	assert_true(await _bot.use(spot, 4.0), "took it")
	await _bot.seconds(0.4)
	assert_true(_quests.is_objective_done(quest, objective))


func _is_heist_on(id: StringName) -> void:
	assert_eq(HeistSystem.current(get_tree()).state_of(id), HeistSystem.RUNNING)


func test_the_gearbox_in_the_rail_yard() -> void:
	var before: Array[StringName] = [&"magda", &"scrap", &"electronics", &"tape"]
	await _take(&"region.stacks", &"quest.river.engine", before, &"take")
	_is_heist_on(&"heist.river.gearbox")


func test_the_valve_in_the_clinic() -> void:
	await _take(&"region.millrace", &"quest.signal.mast", [&"look"], &"xray")
	_is_heist_on(&"heist.signal.valve")


func test_the_sheet_at_the_chapel() -> void:
	await _take(&"region.coldwater", &"quest.under.survey", [&"ask"], &"sheet")
	_is_heist_on(&"heist.under.sheet")


func test_the_blade_in_the_parking_garage() -> void:
	await _take(&"region.brennock", &"quest.air.rotor", [], &"take")
	assert_eq(InventoryComponent.of(_bot.player).count_of(&"item.rotor_blade"), 1)


func test_the_instruments_at_the_relay_station() -> void:
	await _take(&"region.buffer", &"quest.air.avionics", [], &"take")
	_is_heist_on(&"heist.air.instruments")


func test_the_uniform_at_the_field_hospital() -> void:
	await _take(&"region.buffer", &"quest.paper.uniform", [], &"find")
	_is_heist_on(&"heist.paper.uniform")
