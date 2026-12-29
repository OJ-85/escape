extends RegionStoryTest
## Quits to the menu in the middle of everything that a player can be in the middle of, and
## continues. A player always loads into a world that is still being built, which calling
## `load_state` on a running world does not show. See docs/features/saves.md.
##
## Whoever adds something that goes on for a while adds a test here.

const NIGHT: float = 23.2


## Quits, continues, and checks what holds everywhere: the player is alive, on ground that is
## there, and where they were. `moves` is for pieces that begin again at their own start.
func _quit_and_continue(moves: bool = false) -> void:
	if is_failing():
		return
	var before: Vector2 = _bot.player.global_position
	var level: Layers.Level = LevelBody.level_of(_bot.player)
	var health: float = HealthComponent.of(_bot.player).health
	await _flow.open_menu()
	assert_eq(GameFlow.state, GameFlow.State.MENU, "the menu is open")
	await _flow.continue_game()
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, "the run goes on")
	_settle_in()
	await _bot.frames(3)
	_check_ground()
	assert_eq(LevelBody.level_of(_bot.player), level, "on the same level")
	assert_almost_eq(HealthComponent.of(_bot.player).health, health, 1.0)
	if not moves:
		assert_lt(_bot.player.global_position.distance_to(before), Units.m(1.5), "same place")
	# Whatever was going on has to go on, and not only open again for a moment.
	await _bot.seconds(2.0)
	_check_ground()


func _check_ground() -> void:
	var at: Vector2 = _bot.player.global_position
	var maps: Array[Node] = get_tree().get_nodes_in_group(MapLocation.GROUP)
	assert_true(
		maps.any(func(map: Node) -> bool: return (map as MapLocation).bounds().has_point(at)),
		"the player stands on a map"
	)
	assert_gt(WorldStreamer.current(get_tree()).chunks().size(), 0, "the ground is there")


func _run_command(line: String) -> void:
	gut.p("%s -> %s" % [line, Debug.execute(line)])
	await _bot.seconds(0.5)


func _go_to(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at, level)
	await _bot.frames(10)


# --- The ways out


func test_the_trial_trip_on_the_river() -> void:
	await _open(&"region.stacks")
	await _check_river("trial")


func test_the_night_trip_on_the_river() -> void:
	await _open(&"region.stacks")
	await _check_river("night")


func _check_river(course: String) -> void:
	var shore: Vector2 = _bot.player.global_position
	await _run_command("river " + course)
	await _quit_and_continue(true)
	var run: RiverRun = RiverRun.current(get_tree())
	assert_eq(run.course_name, StringName(course))
	if not run.is_open():
		return
	assert_lt(_bot.player.global_position.distance_to(run.boat.global_position), Units.m(3.0))
	assert_false(_bot.player.call(&"has_control") as bool, "aboard")
	# The way back is remembered too.
	run.finish(RiverEvents.FINISHED)
	await _bot.seconds(2.5)
	assert_false(run.is_open())
	assert_lt(_bot.player.global_position.distance_to(shore), Units.m(1.0), "back on the shore")
	_check_ground()


func test_the_siege_of_the_mast() -> void:
	await _open(&"region.brennock")
	GameClock.set_time(38, NIGHT)
	var mast: MapLocation = SignalMast.in_world(get_tree())
	await _go_to(mast.markers(&"signal_transmitter")[0].global_position() + Vector2(0.0, 40.0))
	await _bot.seconds(1.5)
	await _run_command("signal ready")
	await _bot.seconds(1.5)
	await _run_command("signal ready")
	await _run_command("signal start")
	var system: SignalSystem = SignalSystem.current(get_tree())
	assert_true(system.is_siege(), "the siege is on")
	await _run_command("signal sent")
	system.load_reel()
	await _bot.seconds(8.0)
	assert_true(system.is_on_air(), "trouble %s" % system.trouble())
	var minutes: float = system.broadcast.minutes_left()
	await _quit_and_continue()
	system = SignalSystem.current(get_tree())
	assert_true(system.is_siege(), "the siege goes on")
	assert_not_null(system.plan, "more waves come")
	assert_eq(system.broadcast.reel, 1)
	assert_true(system.is_on_air(), "trouble %s" % system.trouble())
	assert_lt(system.broadcast.minutes_left(), minutes, "it keeps sending")


func test_the_night_at_the_airfield() -> void:
	await _open(&"region.coldwater")
	await _begin_the_air_finale()
	var field: AirField = AirField.current(get_tree())
	field.defence.worked = 40.0
	field.defence.damage(field.defence.hull_max() * 0.4)
	var hull: float = field.defence.hull
	await _quit_and_continue()
	field = AirField.current(get_tree())
	assert_not_null(field.defence, "the night goes on")
	if field.defence != null:
		assert_gt(field.defence.worked, 40.0, "and so does the work")
		assert_almost_eq(field.defence.hull, hull, field.defence.hull_max() * 0.1)


func test_the_flight() -> void:
	await _open(&"region.coldwater")
	await _begin_the_air_finale()
	await _run_command("air held")
	await _bot.seconds(1.0)
	if _quests.stage_of(AirField.FINALE) == &"board":
		_quests.finish_objective(AirField.FINALE, _first_objective(AirField.FINALE))
		await _bot.seconds(1.0)
	assert_eq(_quests.stage_of(AirField.FINALE), &"fly")
	assert_not_null(AirField.current(get_tree()).flight, "in the air")
	await _quit_and_continue()
	assert_not_null(AirField.current(get_tree()).flight, "in the air again")
	assert_eq(_quests.stage_of(AirField.FINALE), &"fly")


func _begin_the_air_finale() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var map: MapLocation = node as MapLocation
		if map.location_id == &"location.coldwater.tanner_field":
			var at: Vector2 = map.markers(&"air_helicopter")[0].global_position()
			await _go_to(at + Vector2(0.0, Units.m(5.0)))
	GameClock.set_time(38, NIGHT)
	await _run_command("air begin")
	await _bot.seconds(1.0)
	for _stage: int in 4:
		if _quests.stage_of(AirField.FINALE) in [&"hold", &""]:
			break
		_quests.finish_objective(AirField.FINALE, _first_objective(AirField.FINALE))
		await _bot.seconds(0.5)
	assert_eq(_quests.stage_of(AirField.FINALE), &"hold")


func test_the_gallery_below_the_line() -> void:
	await _open(&"region.coldwater")
	await _run_command("under go")
	await _bot.seconds(1.0)
	await _run_command("under blow")
	assert_true(UnderSystem.current(get_tree()).is_open())
	await _quit_and_continue()
	assert_true(UnderSystem.current(get_tree()).is_open(), "still down there")
	assert_eq(UnderSystem.current(get_tree()).charges_left(), UnderSystem.FALLS - 1)


func test_the_collapse_below_the_line() -> void:
	await _open(&"region.coldwater")
	await _run_command("under go")
	await _bot.seconds(1.0)
	for _fall: int in UnderSystem.FALLS:
		await _run_command("under blow")
	assert_true(UnderSystem.current(get_tree()).is_collapsing())
	await _quit_and_continue()
	assert_true(UnderSystem.current(get_tree()).is_collapsing(), "the roof still comes down")


func test_the_line_at_checkpoint_9() -> void:
	await _open(&"region.buffer")
	await _run_command("paper")
	await _run_command("disguise on")
	await _go_to_the_line()
	_quests.set_flag(&"paper.papers_ok")
	await _bot.seconds(2.0)
	assert_eq(_quests.stage_of(PaperCheckpoint.QUEST), &"line")
	assert_true(PaperCheckpoint.current(get_tree()).is_open())
	await _quit_and_continue()
	assert_eq(_quests.stage_of(PaperCheckpoint.QUEST), &"line", "nobody was caught")
	assert_true(PaperCheckpoint.current(get_tree()).is_open(), "the shift is there")
	assert_false(PaperDisguise.current(get_tree()).is_blown())


func test_the_blood_test_at_checkpoint_9() -> void:
	await _open(&"region.buffer")
	await _run_command("paper")
	await _run_command("disguise on")
	await _go_to_the_line()
	_quests.set_flag(&"paper.papers_ok")
	await _bot.seconds(2.0)
	_quests.set_flag(PaperCheckpoint.CALLED)
	await _bot.seconds(1.0)
	assert_eq(_quests.stage_of(PaperCheckpoint.QUEST), &"blood")
	await _quit_and_continue()
	assert_eq(_quests.stage_of(PaperCheckpoint.QUEST), &"blood", "nobody was caught")
	var checkpoint: PaperCheckpoint = PaperCheckpoint.current(get_tree())
	assert_true(checkpoint.cast.has(PaperCheckpoint.ILVES), "somebody is there to do the test")


func _go_to_the_line() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var map: MapLocation = node as MapLocation
		if map.location_id == PaperCheckpoint.LOCATION:
			var front: PackedFloat64Array = Content.tuning(&"paper").numbers("cells.front")
			await _go_to(map.cell_to_world(Vector2i(int(front[0]) + 3, int(front[1]))))


# --- A place that is gone


## Saves from before the river could be continued hold a player who stands in the void.
func test_a_player_saved_in_the_void_wakes_beside_the_bed() -> void:
	await _open(&"region.stacks")
	var bed: Vector2 = DeathSystem.current(get_tree()).wake_at
	_bot.player.global_position = Vector2(0.0, Units.m(4000.0))
	await _quit_and_continue(true)
	assert_push_warning("where nothing is")
	assert_lt(_bot.player.global_position.distance_to(bed), Units.m(1.0))


# --- Dens and bosses


func test_the_den_mother() -> void:
	await _check_den_boss(&"region.millrace", "millrace.school", &"enemy.den_mother")


func test_the_deep_choir() -> void:
	await _check_den_boss(&"region.coldwater", "coldwater.mine", &"enemy.deep_choir")


## Leaves the mine with the shift horn still humming.
func test_leaving_the_mine_with_the_power_on() -> void:
	await _open(&"region.coldwater")
	await _run_command("den enter coldwater.mine")
	for node: Node in get_tree().get_nodes_in_group(MineHorn.GROUP):
		await _go_to((node as Node2D).global_position, DenSystem.BELOW)
		break
	assert_gt(get_tree().get_node_count_in_group(MineHorn.GROUP), 0, "a horn is near")
	await _run_command("den light")
	await _run_command("den leave")
	assert_false(DenSystem.current(get_tree()).is_open())


func test_the_foreman() -> void:
	await _check_den_boss(&"region.stacks", "stacks.refinery", &"enemy.foreman")


func _check_den_boss(region: StringName, den: String, boss_id: StringName) -> void:
	await _open(region)
	await _run_command("den enter " + den)
	var dens: DenSystem = DenSystem.current(get_tree())
	assert_true(dens.is_open())
	# Beside the boss, so that the fight has really begun.
	for marker: MapMarker in _markers_in_den(boss_id):
		await _go_to(marker.global_position() + Vector2(0.0, Units.m(4.0)), DenSystem.BELOW)
	await _run_command("den wake")
	var pack: int = dens.pack_left()
	await _check_boss(boss_id)
	dens = DenSystem.current(get_tree())
	assert_true(dens.is_open(), "still in the den")
	if dens.is_open():
		assert_eq(dens.def.id, StringName("den." + den))
		assert_gt(dens.pack_left(), 0)
		assert_lte(dens.pack_left(), pack + 6, "nobody is there twice")


func _markers_in_den(boss_id: StringName) -> Array[MapMarker]:
	var result: Array[MapMarker] = []
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(&"spawn"):
			if marker.text("enemy") == String(boss_id):
				result.append(marker)
	return result


func test_the_gavel() -> void:
	await _open(&"region.buffer")
	await _go_to_boss(&"enemy.gavel")
	await _check_boss(&"enemy.gavel")


func test_the_alpha_of_the_roost() -> void:
	await _open(&"region.brennock")
	await _go_to_boss(&"enemy.roost_alpha")
	await _check_boss(&"enemy.roost_alpha")


func _go_to_boss(boss_id: StringName) -> void:
	var marker: MapMarker = _marker(&"spawn", "enemy", boss_id)
	await _go_to(marker.global_position() + Vector2(0.0, Units.m(4.0)), marker.level)
	await _bot.seconds(1.0)


func _check_boss(boss_id: StringName) -> void:
	var boss: Node2D = _find(boss_id)
	assert_not_null(boss, "the boss is there")
	if boss == null:
		return
	var health: HealthComponent = HealthComponent.of(boss)
	health.health = health.max_health * 0.5
	await _bot.seconds(1.0)
	var left: float = health.health
	await _quit_and_continue()
	boss = _find(boss_id)
	assert_not_null(boss, "the boss is still there")
	if boss != null:
		assert_almost_eq(HealthComponent.of(boss).health, left, left * 0.1, "and still hurt")
		assert_eq(_count(boss_id), 1, "there is only one")


func _find(boss_id: StringName) -> Node2D:
	for node: Node in _everybody():
		if node.get(&"def_id") == boss_id and not HealthComponent.of(node).is_dead():
			return node as Node2D
	return null


func _count(boss_id: StringName) -> int:
	return (
		_everybody().filter(func(node: Node) -> bool: return node.get(&"def_id") == boss_id).size()
	)


func _everybody() -> Array[Node]:
	var tree: SceneTree = get_tree()
	return tree.get_nodes_in_group(Groups.INFECTED) + tree.get_nodes_in_group(HumanSystem.UNITS)


func _first_objective(quest: StringName) -> StringName:
	var def: QuestDef = Content.registry(&"quests").get_def(quest) as QuestDef
	return StringName(def.objectives(_quests.stage_of(quest))[0]["id"] as String)
