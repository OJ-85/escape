extends ScenarioTest
## A bot takes all ten jobs of The Buffer in conversation, does them, and reports back.

const PLACES: Dictionary[String, String] = {
	"sorrel": "culvert_camp",
	"pike": "culvert_camp",
	"doyle": "culvert_camp",
	"okafor": "field_hospital",
	"amsel": "field_hospital",
}

var quests: QuestLog = null


func before_each() -> void:
	Content.tuning(&"npc").override("unseen_m", 0.0)
	sandbox = Bot.load_sandbox("buffer/region")
	# A run in which the burn pit and the lost convoy both stand.
	sandbox.run_seed = 20
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true
	quests = QuestLog.current(get_tree())


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	super()


func _quest(job: String) -> StringName:
	return StringName("quest.buffer.job_" + job)


func _go(at: Vector2) -> void:
	sandbox.player.call(&"place", at, Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(at)
	await wait_physics_frames(3)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))


func _spot(id: String) -> Vector2:
	return StorySpot.find(get_tree(), StringName(id)).position


## Speaks with somebody, gives the answers in order and says goodbye.
func _talk(who: String, answers: Array[String] = []) -> void:
	var place: StringName = StringName("location.buffer." + PLACES[who])
	for node: Node in sandbox.find_children("*", "MapLocation", true, false):
		var map: MapLocation = node as MapLocation
		if map.location_id == place:
			for marker: MapMarker in map.markers(&"spawn"):
				if marker.text("npc", "") == "npc.buffer." + who:
					await _go(marker.global_position() + Vector2(0, Units.m(1.5)))
	await seconds(1.0)
	var person: Npc = NpcSystem.current(get_tree()).find(StringName("npc.buffer." + who))
	assert_not_null(person, who)
	assert_true(await bot.use(person, 15.0), "reached %s" % who)
	await wait_physics_frames(3)
	for wanted: String in answers + (["buffer.%s.bye" % who] as Array[String]):
		assert_true(await _answer(wanted), wanted)
	await wait_physics_frames(6)


func _answer(wanted: String) -> bool:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	for _step: int in 60:
		if not stage.is_open():
			return false
		var screen: DialogueScreen = stage.screen
		for index: int in screen.runner.choices.size():
			if screen.runner.choices[index]["text_key"] == wanted and screen.is_revealed():
				screen.answer(index)
				return true
		screen.proceed()
		await wait_physics_frames(2)
	return false


func _take(who: String, job: String) -> void:
	await _talk(who, ["buffer.job_%s.topic" % job, "buffer.job_%s.yes" % job])
	assert_eq(quests.state_of(_quest(job)), QuestLog.ACTIVE, job)


func _report(who: String, job: String) -> void:
	await _talk(who)
	assert_eq(quests.state_of(_quest(job)), QuestLog.COMPLETED, job)


## Goes to a place and uses it, as an `interact` objective wants.
func _use_spot(id: String) -> void:
	await _go(_spot(id) + Vector2(0, Units.m(1)))
	var spot: Node2D = null
	for node: Node in sandbox.find_children("*", "StoryPlace", true, false):
		if (node as Node2D).global_position.distance_to(_spot(id)) < 8.0:
			spot = node as Node2D
	assert_not_null(spot, id)
	assert_true(await bot.use(spot, 15.0), id)
	await wait_physics_frames(6)


func test_the_jobs_of_the_deserters() -> void:
	await _take("sorrel", "tags")
	await _use_spot("buffer.burn_pit.tags")
	await _report("sorrel", "tags")

	await _take("sorrel", "drones")
	for index: int in 3:
		var drone: HumanUnit = HumanSystem.current(get_tree()).spawn(
			&"enemy.fca_drone",
			sandbox.player.global_position + Vector2(Units.m(4.0), 0),
			Layers.Level.STREET
		)
		await wait_physics_frames(2)
		drone.hurtbox.receive(
			DamageInfo.create(500.0, DamageInfo.PIERCE, sandbox.player, &"player")
		)
		await wait_physics_frames(2)
	await seconds(0.5)
	await _report("sorrel", "drones")

	await _take("sorrel", "lights")
	MilitarySystem.current(get_tree()).cut(&"location.buffer.post_kestrel")
	await seconds(0.5)
	await _report("sorrel", "lights")


func test_the_jobs_of_the_sapper_and_the_quartermaster() -> void:
	await _take("pike", "mines")
	MilitarySystem.current(get_tree()).mines_disarmed = 6
	await seconds(0.5)
	await _report("pike", "mines")

	await _take("pike", "gavel")
	quests.set_flag(&"buffer.gavel_dead")
	await seconds(0.5)
	await _report("pike", "gavel")

	await _take("doyle", "manifest")
	await _use_spot("buffer.convoy.manifest")
	await _report("doyle", "manifest")


func test_the_jobs_of_the_authority() -> void:
	var factions: Factions = Factions.current(get_tree())
	assert_true(factions.is_hostile(&"faction.fca"))
	await _take("okafor", "records")
	await _use_spot("buffer.hospital.records")
	await _report("okafor", "records")

	await _take("okafor", "samples")
	Debug.execute("give bloom 3")
	await _report("okafor", "samples")

	await _take("amsel", "letters")
	await _use_spot("buffer.trench.letters")
	await _report("amsel", "letters")

	await _take("amsel", "list")
	await _use_spot("buffer.pens.list")
	await _report("amsel", "list")
	assert_true(quests.has_flag(&"buffer.list_filed"))
	assert_false(factions.is_hostile(&"faction.fca"), "it no longer shoots on sight")


func test_the_list_can_go_to_the_deserters_instead() -> void:
	for job: String in ["records", "letters"]:
		Debug.execute("quest finish quest.buffer.job_%s" % job)
	Debug.execute("quest start quest.buffer.job_list")
	await _use_spot("buffer.pens.list")
	await _report("sorrel", "list")
	assert_true(quests.has_flag(&"buffer.list_read"))


func test_the_quartermaster_trades() -> void:
	await _talk("doyle")
	var trader: TraderDef = Content.registry(&"traders").get_def(&"trader.buffer.doyle")
	assert_eq(trader.npc, &"npc.buffer.doyle")
