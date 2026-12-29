extends ScenarioTest
## A bot does all ten jobs of the Ferrymen, with the real map, people and conversations. It is
## carried from place to place, and the dens are cleared by command: their fights and the walk
## through the district have tests of their own.

const RUIZ: StringName = &"npc.stacks.ruiz"
const TAM: StringName = &"npc.stacks.tam"
const MERCER: StringName = &"npc.stacks.mercer"
const VOSS: StringName = &"npc.stacks.voss"
const FERRYMEN: StringName = &"faction.ferrymen"
const BYE: Array[String] = [
	"stacks.ruiz.bye", "stacks.tam.bye", "stacks.mercer.bye", "stacks.voss.bye"
]

var _before: int = 0


func before_each() -> void:
	super()
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)
	sandbox = Bot.load_sandbox("stacks/stacks")
	sandbox.run_seed = 1
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	super()


# --- What the bot can do


func _quests() -> QuestLog:
	return QuestLog.current(get_tree())


func _put(at: Vector2, level: Layers.Level) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	sandbox.player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)
	await bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(5000.0, DamageInfo.FALL))
	await seconds(1.2)


func _use(thing: Node2D, hold_seconds: float = 2.0) -> bool:
	var level: Layers.Level = LevelBody.level_of(thing)
	for offset: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		sandbox.player.call(&"place", thing.global_position + offset * Units.m(0.9), level)
		await bot.frames(5)
		if await bot.use(thing, 1.5 + hold_seconds):
			return true
	return false


func _marker(type: StringName, key: String, value: String) -> MapMarker:
	for node: Node in sandbox.find_children("*", "MapLocation", true, false):
		for marker: MapMarker in (node as MapLocation).markers(type):
			if marker.text(key) == value:
				return marker
	return null


func _talk(npc: StringName, answers: Array[String] = []) -> void:
	var home: Vector2 = _marker(&"spawn", "npc", npc).global_position()
	await _put(home + Vector2.DOWN * Units.m(2.0), Layers.Level.STREET)
	var people: NpcSystem = NpcSystem.current(get_tree())
	await bot.wait_until(func() -> bool: return people.find(npc) != null, 5.0)
	assert_true(await _use(people.find(npc)), "reached %s" % npc)
	await _say(answers)


func _use_place(id: String) -> void:
	var marker: MapMarker = _marker(StorySpot.MARKER, "id", id)
	await _put(marker.global_position(), marker.level)
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == StringName(id):
			assert_true(await _use(node as Node2D, (node as StoryPlace).hold_seconds), id)
			return
	fail_test("%s is not there" % id)


func _clear_den(den: StringName) -> void:
	DenSystem.current(get_tree()).state_of(den).is_cleared = true
	await seconds(1.0)


func _take(npc: StringName, job: String) -> void:
	await _talk(npc, ["stacks.job_%s.topic" % job, "stacks.job_%s.a_c1" % job])
	_expect(job, QuestLog.ACTIVE)


func _expect(job: String, state: StringName) -> void:
	assert_eq(_quests().state_of(StringName("quest.stacks.job_" + job)), state, job)


func _done(job: String) -> void:
	_expect(job, &"completed")


func _give(item: StringName, count: int) -> void:
	InventoryComponent.of(sandbox.player).give(ItemStack.create(item, count))


## Gives the answers in order. Where none is wanted any more, it says goodbye.
func _say(answers: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = answers.duplicate()
	for _step: int in 600:
		if not stage.is_open():
			break
		var screen: DialogueScreen = stage.screen
		if screen.is_revealed() and not screen.runner.choices.is_empty():
			var index: int = _pick(screen.runner.choices, left)
			if index < 0:
				fail_test("no way on from %s" % [screen.runner.choices])
				return
			screen.answer(index)
		else:
			screen.proceed()
		await bot.frames(2)
	assert_eq(left, [] as Array[String], "every answer was offered")
	await bot.seconds(0.6)


func _pick(choices: Array, left: Array[String]) -> int:
	for index: int in choices.size():
		var key: String = (choices[index] as Dictionary)["text_key"]
		if not left.is_empty() and key == left[0]:
			left.pop_front()
			return index
	for index: int in choices.size():
		var key: String = (choices[index] as Dictionary)["text_key"]
		if key in BYE:
			return index
	return -1


## Mercer and Ruiz give most jobs only to somebody who has brought the manifest.
func _get_known() -> void:
	for _stage: int in 2:
		Debug.execute("quest start stacks.job_manifest")
		Debug.execute("quest finish stacks.job_manifest")
		await seconds(0.6)
	_done("manifest")
	_before = Factions.current(get_tree()).reputation(FERRYMEN)
	var bag: InventoryComponent = InventoryComponent.of(sandbox.player)
	bag.spend(&"item.fuel", bag.count_of(&"item.fuel"))


# --- The jobs


func test_tam_gets_his_lights() -> void:
	await _take(TAM, "beacon")
	await _use_place("stacks.port.beacon")
	await _talk(TAM)
	_done("beacon")
	await _take(TAM, "harbour")
	var switch: MapMarker = _marker(&"power_switch", "circuit", "harbour")
	await _put(switch.global_position(), Layers.Level.STREET)
	for circuit: String in ["lamps", "harbour"]:
		for node: Node in sandbox.find_children("*", "IndustrialSwitch", true, false):
			var each: IndustrialSwitch = node as IndustrialSwitch
			if each.circuit == StringName(circuit) and each.marker.location == switch.location:
				assert_true(await _use(each), circuit)
	await _talk(TAM)
	_done("harbour")


func test_ruiz_gets_her_district_back() -> void:
	await _take(RUIZ, "manifest")
	await _use_place("stacks.yard.manifest")
	await _talk(RUIZ)
	_done("manifest")
	await _take(RUIZ, "fuel")
	_give(&"item.fuel", 4)
	await _talk(RUIZ)
	_done("fuel")
	await _take(RUIZ, "silos")
	await _clear_den(&"den.stacks.grain_silos")
	await _talk(RUIZ)
	_done("silos")
	await _take(RUIZ, "foreman")
	await _clear_den(&"den.stacks.refinery")
	await _talk(RUIZ)
	_done("foreman")
	assert_gt(Factions.current(get_tree()).reputation(FERRYMEN), 40)


func test_mercer_gets_her_goods() -> void:
	await _take(MERCER, "doses")
	_give(&"item.suppressant", 2)
	await _talk(MERCER)
	_done("doses")
	await _take(MERCER, "samples")
	await _use_place("stacks.campus.samples")
	await _talk(MERCER)
	_done("samples")
	await _get_known()
	await _take(MERCER, "cold")
	await _clear_den(&"den.stacks.cold_store")
	await _talk(MERCER)
	_done("cold")


func test_the_debt_can_be_collected() -> void:
	await _get_known()
	await _take(MERCER, "debt")
	await _talk(VOSS, ["stacks.debt_voss.a_c1"])
	await _talk(MERCER, ["stacks.job_debt_done.c_fuel"])
	_done("debt")
	assert_eq(InventoryComponent.of(sandbox.player).count_of(&"item.fuel"), 0)
	assert_eq(Factions.current(get_tree()).reputation(FERRYMEN), _before + 14)


func test_the_debt_can_be_let_go() -> void:
	await _get_known()
	await _take(MERCER, "debt")
	await _talk(VOSS, ["stacks.debt_voss.a_c2"])
	await _talk(MERCER, ["stacks.job_debt_done.c_empty"])
	_done("debt")
	assert_eq(Factions.current(get_tree()).reputation(FERRYMEN), _before)
