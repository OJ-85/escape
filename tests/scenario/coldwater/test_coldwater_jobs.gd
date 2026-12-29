extends ScenarioTest
## A bot does all ten jobs of the Choir in the real valley: it takes each from the person who has
## it, does it, and is paid. It is carried from place to place, and the dens are marked as
## cleared, because the walk and the dens have scenarios of their own.

const PERSON: String = "npc.coldwater.%s"

var quests: QuestLog = null


func before_each() -> void:
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
	sandbox = Bot.load_sandbox("coldwater")
	sandbox.run_seed = 1
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true
	quests = QuestLog.current(get_tree())


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	super()


func _put(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	sandbox.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	# People take their places about twice a second.
	await seconds(1.0)


func _home_of(who: String) -> Vector2:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(&"spawn"):
			if marker.text("npc") == PERSON % who:
				return marker.global_position()
	fail_test("%s lives nowhere" % who)
	return Vector2.ZERO


## Speaks with somebody, gives the answers in order and lets the conversation end.
func _talk(who: String, answers: Array[String] = []) -> void:
	await _put(_home_of(who) + Vector2(0, Units.m(1.2)))
	var person: Npc = NpcSystem.current(get_tree()).find(StringName(PERSON % who))
	assert_true(await bot.use(person, 10.0), "reached %s" % who)
	var stage: DialogueStage = DialogueStage.current(get_tree())
	await wait_physics_frames(3)
	for wanted: String in answers:
		assert_true(await _answer(stage, wanted), wanted)
	if answers.is_empty():
		await _answer(stage, "")
	await seconds(0.5)
	assert_false(stage.is_open(), "the conversation with %s is over" % who)


## Reads on until the answer is offered, or to the end if there is none to give.
func _answer(stage: DialogueStage, wanted: String) -> bool:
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


func _use_place(place: String) -> void:
	var id: StringName = StringName("coldwater." + place)
	var spot: StorySpot = StorySpot.find(get_tree(), id)
	await _put(spot.position, spot.level)
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == id:
			assert_true(await bot.use(node as Node2D, 15.0), "used %s" % place)
			return
	fail_test("%s is not there" % place)


func _take(job: String, who: String) -> void:
	var key: String = "coldwater.job_%s." % job
	assert_eq(quests.state_of(_id(job)), QuestLog.AVAILABLE, job)
	await _talk(who, [key + "topic", key + "yes", "coldwater.%s.bye" % who])
	assert_eq(quests.state_of(_id(job)), QuestLog.ACTIVE, job)


func _expect_paid(job: String, before: int) -> void:
	assert_eq(quests.state_of(_id(job)), QuestLog.COMPLETED, job)
	assert_gt(_standing(), before, "the Choir thinks better of whoever did %s" % job)


func _standing() -> int:
	return Factions.current(get_tree()).reputation(&"faction.choir")


func _id(job: String) -> StringName:
	return StringName("quest.coldwater.job_" + job)


func _clear_den(den: String) -> void:
	DenSystem.current(get_tree()).state_of(StringName("den.coldwater." + den)).is_cleared = true
	await seconds(0.5)


func test_all_ten_jobs_can_be_taken_and_done() -> void:
	assert_eq(quests.state_of(_id("mine")), QuestLog.LOCKED, "Tobin does not trust a stranger")
	await _deliver("food", "loam", "canned_food 4")
	await _visit("hives", "loam", ["beekeeper.hives"])
	await _break_den("creamery", "loam")
	await _visit("graves", "edda", ["company_row.graves", "chapel.graves"])
	await _visit("altar", "edda", ["chapel.altar"])
	await _break_den("sawmill", "edda")
	await _visit("tower", "tobin", ["fire_tower.top"])
	await _kill_callers()
	await _break_den("mine", "tobin")
	await _deliver("bloom", "wick", "bloom 3")


func _deliver(job: String, who: String, goods: String) -> void:
	var before: int = _standing()
	await _take(job, who)
	Debug.execute("give " + goods)
	await _talk(who)
	assert_eq(
		InventoryComponent.of(bot.player).count_of(StringName("item." + goods.get_slice(" ", 0))), 0
	)
	_expect_paid(job, before)


func _visit(job: String, who: String, places: Array[String]) -> void:
	var before: int = _standing()
	await _take(job, who)
	for place: String in places:
		await _use_place(place)
	await _talk(who)
	_expect_paid(job, before)


func _break_den(den: String, who: String) -> void:
	var before: int = _standing()
	await _take(den, who)
	await _clear_den(den)
	await _talk(who)
	_expect_paid(den, before)


func _kill_callers() -> void:
	var before: int = _standing()
	await _take("callers", "tobin")
	for _index: int in 2:
		var at: Vector2 = sandbox.player.global_position + Vector2(Units.m(3), 0)
		var caller: Infected = InfectedSystem.current(get_tree()).spawn(
			&"enemy.caller", at, Layers.Level.STREET
		)
		var info: DamageInfo = DamageInfo.create(
			1000.0, DamageInfo.BLUNT, sandbox.player, &"player"
		)
		HealthComponent.of(caller).apply_damage(info)
		await seconds(0.3)
	await _talk("tobin")
	_expect_paid("callers", before)
