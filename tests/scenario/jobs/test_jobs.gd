extends ScenarioTest
## Takes every job in its region, does it, reports and is paid, and takes one again later.

const GIVERS: Dictionary[String, String] = {
	"millrace": "holdouts",
	"brennock": "terminal",
	"stacks": "ferrymen",
	"coldwater": "choir",
	"buffer": "fca"
}
## Runs in which every place that the stories and jobs of a region use stands.
const SEEDS: Dictionary[String, int] = {"buffer": 260}

var _quests: QuestLog = null


func _open(region: String) -> void:
	sandbox = Bot.load_sandbox("side")
	sandbox.set(&"region_id", StringName("region." + region))
	sandbox.run_seed = SEEDS.get(region, sandbox.run_seed)
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	HealthComponent.of(sandbox.player).invulnerable = true
	await wait_physics_frames(3)
	_quests = QuestLog.current(get_tree())


func after_each() -> void:
	GameClock.reset()
	super()


func _go_to(location_id: StringName) -> MapLocation:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id == location_id:
			var middle: Vector2 = location.bounds().get_center()
			sandbox.player.call(&"place", middle, Layers.Level.STREET)
			WorldStreamer.current(get_tree()).load_now(middle)
			for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
				infected.queue_free()
			await bot.navigation_settled()
			return location
	fail_test("%s is not there" % location_id)
	return null


func _kill(infected: Infected) -> void:
	var blow: DamageInfo = DamageInfo.new()
	blow.amount = 100000.0
	blow.team = Groups.PLAYER
	HealthComponent.of(infected).apply_damage(blow)


func _do_work(quest: StringName, objective: Dictionary, giver: StringName) -> void:
	match objective["type"] as String:
		"deliver":
			var item: StringName = StringName(objective["item"] as String)
			var count: int = int(objective["count"] as float)
			InventoryComponent.of(sandbox.player).give(ItemStack.create(item, count))
			StoryEvents.bus().npc_talked.emit(giver)
		"kill":
			for index: int in int(objective["count"] as float):
				var at: Vector2 = sandbox.player.global_position + Vector2(300, 0)
				_kill(
					InfectedSystem.current(get_tree()).spawn(
						StringName(objective["enemy"] as String), at, Layers.Level.STREET
					)
				)
		"reach":
			await _go_to(StringName(objective["location"] as String))
		"clear_out":
			await _go_to(StringName(objective["location"] as String))
			await _clear(quest)
		"handle":
			var location: MapLocation = await _go_to(StringName(objective["location"] as String))
			await _use_spot(quest, location)


## Kills the pack as it comes. One is taken away on the way, as if it had been lost.
func _clear(quest: StringName) -> void:
	var has_lost_one: bool = false
	for _round: int in 60:
		if _quests.stage_of(quest) != &"work":
			return
		await seconds(0.5)
		for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
			if has_lost_one:
				_kill(node as Infected)
			else:
				has_lost_one = true
				node.queue_free()


func _use_spot(quest: StringName, location: MapLocation) -> void:
	assert_true(
		await bot.wait_until(func() -> bool: return _spot_in(location) != null, 5.0),
		"%s has its thing" % quest
	)
	var spot: EncounterSpot = _spot_in(location)
	assert_true(_is_reached(location, spot.global_position), "%s can be walked to" % quest)
	spot.used.emit()


func _spot_in(location: MapLocation) -> EncounterSpot:
	for node: Node in location.get_children():
		var spot: EncounterSpot = node as EncounterSpot
		if spot != null and spot.dialogue == &"" and not spot.is_queued_for_deletion():
			return spot
	return null


func _is_reached(location: MapLocation, at: Vector2) -> bool:
	for marker: MapMarker in location.markers(&"exit"):
		var way: PackedVector2Array = NavigationServer2D.map_get_path(
			sandbox.get_world_2d().navigation_map,
			marker.global_position(),
			at,
			true,
			Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.STREET)
		)
		if not way.is_empty() and way[-1].distance_to(at) < Units.m(0.8):
			return true
	return false


func _work_through(region: String) -> void:
	await _open(region)
	var board: JobDef = (
		Content.registry(JobBoard.KIND).get_def(StringName("job.%s.board" % GIVERS[region]))
		as JobDef
	)
	for each: ContentDef in Content.registry(JobBoard.KIND).all():
		if String(each.id).get_slice(".", 1) != GIVERS[region]:
			continue
		for quest: StringName in (each as JobDef).quests():
			assert_true(_quests.start(quest), "%s starts" % quest)
			var def: QuestDef = Content.quests.get_def(quest) as QuestDef
			var objective: Dictionary = (def.stages[0]["objectives"] as Array)[0]
			await _do_work(quest, objective, board.giver)
			await seconds(0.5)
			if def.stages.size() > 1:
				assert_eq(_quests.stage_of(quest), &"report", "%s is done" % quest)
				StoryEvents.bus().npc_talked.emit(board.giver)
				await bot.frames(2)
			var ended: StringName = _quests.progress_of(quest).state
			assert_eq(ended, QuestLog.COMPLETED, "%s is paid" % quest)
			GameClock.set_time(GameClock.day() + 3, 12.0)
			assert_eq(_quests.state_of(quest), QuestLog.AVAILABLE, "%s can be had again" % quest)


func test_jobs_of_millrace() -> void:
	await _work_through("millrace")


func test_jobs_of_brennock() -> void:
	await _work_through("brennock")


func test_jobs_of_the_stacks() -> void:
	await _work_through("stacks")


func test_jobs_of_coldwater() -> void:
	await _work_through("coldwater")


func test_jobs_of_the_buffer() -> void:
	await _work_through("buffer")


## The giver lists three, and the way back to the list leads on.
func test_the_board_offers_three() -> void:
	await _open("millrace")
	var talk: DialogueDef = (
		Content.registry(DialogueDef.KIND).get_def(&"dialogue.jobs.holdouts_offer") as DialogueDef
	)
	var runner: DialogueRunner = DialogueRunner.new()
	runner.begin(talk)
	while runner.choices.is_empty() and not runner.is_over:
		runner.advance()
	assert_eq(runner.choices.size(), JobBoard.JOBS_A_DAY + 1)
	runner.choose(0)
	while runner.choices.is_empty() and not runner.is_over:
		runner.advance()
	runner.choose(0)
	while not runner.is_over:
		runner.advance()
	assert_eq(
		(
			_quests
			. active()
			. filter(func(id: StringName) -> bool: return String(id).begins_with("quest.jobs."))
			. size()
		),
		1
	)
