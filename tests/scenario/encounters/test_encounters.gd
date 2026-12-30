extends ScenarioTest
## Sets up every encounter in its region and goes through every answer of every conversation in
## it. None may leave the game paused, a conversation open or anything behind in the world.

const MAX_WAYS: int = 60

var _director: EncounterDirector = null


func _open(region: String) -> void:
	sandbox = Bot.load_sandbox("encounters")
	sandbox.set(&"region_id", StringName("region." + region))
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	_director = sandbox.get(&"director") as EncounterDirector
	_director.picker.next_at = INF
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true


func _regions_of(def: EncounterDef) -> String:
	for region: StringName in def.regions:
		if RegionDef.exists(StringName("region.%s" % region)):
			return String(region)
	return "millrace"


func _begin(def: EncounterDef) -> bool:
	for place: RegionPlace in (sandbox.get(&"plan") as RegionPlan).places:
		var from: Vector2i = place.cell + place.info().exits[0]
		sandbox.player.call(&"place", _director.ground().plan.cell_to_world(from), 1)
		if _director.begin(def):
			WorldStreamer.current(get_tree()).load_now(_director.stage.at)
			if not _director.stage.is_standing:
				_director.stage.raise()
			await bot.frames(3)
			return true
	return false


func _talks_of(def: EncounterDef) -> Array[DialogueDef]:
	var result: Array[DialogueDef] = []
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		var talk: DialogueDef = each as DialogueDef
		# Somebody the player meets twice has a conversation for each time.
		if talk.when.is_empty() or talk.when[0].get("encounter", "") != String(def.id):
			continue
		for piece: Dictionary in def.pieces:
			var is_theirs: bool = piece.get("person", "") == String(talk.npc)
			if is_theirs or piece.get("dialogue", "") == String(talk.id):
				if talk not in result:
					result.append(talk)
	return result


## Goes one way through a conversation. `ways` holds the answers so far, and is counted up like
## a number, so that calling this again and again takes every way there is.
func _walk(talk: DialogueDef, ways: Array[int]) -> bool:
	var runner: DialogueRunner = DialogueRunner.new()
	runner.begin(talk)
	var depth: int = 0
	var widths: Array[int] = []
	for _step: int in 200:
		if runner.is_over:
			break
		if runner.choices.is_empty():
			runner.advance()
			continue
		if ways.size() <= depth:
			ways.append(0)
		widths.append(runner.choices.size())
		# A hub can be asked again and again. After a few rounds, take the last answer.
		runner.choose(ways[depth] if depth < 5 else runner.choices.size() - 1)
		depth += 1
	assert_true(runner.is_over, "%s ends after %s" % [talk.id, ways])
	ways.resize(mini(depth, 5))
	while not ways.is_empty():
		ways[-1] += 1
		if ways[-1] < widths[ways.size() - 1]:
			return true
		ways.pop_back()
	return false


func _fill_pockets() -> void:
	for id: String in [
		"suppressant",
		"canned_food",
		"scrap",
		"bandage",
		"respirator_filter",
		"electronics",
		"water_bottle",
		"wood",
		"cloth",
		"tape",
		"padded_jacket",
		"lockpick"
	]:
		var item: StringName = StringName("item." + id)
		var bag: InventoryComponent = InventoryComponent.of(sandbox.player)
		if bag.count_of(item) < 6:
			bag.give(ItemStack.create(item, 6))


func _nodes_left() -> int:
	var count: int = get_tree().get_nodes_in_group(Groups.HUMAN).size()
	return count + sandbox.find_children("*", "EncounterSpot", true, false).size()


func _run_through(region: String) -> void:
	await _open(region)
	for each: ContentDef in Content.registry(EncounterPicker.KIND).all():
		var def: EncounterDef = each as EncounterDef
		if _regions_of(def) != region:
			continue
		for talk: DialogueDef in _talks_of(def):
			for roll: float in [0.0, 1.0]:
				var ways: Array[int] = []
				for _way: int in MAX_WAYS:
					if not await _begin(def):
						fail_test("%s finds no room" % def.id)
						return
					_director.stage.roll = roll
					_fill_pockets()
					var has_more: bool = _walk(talk, ways)
					if not has_more:
						break
		await _leave(def)


## Whoever stays away long enough finds the road empty again.
func _leave(def: EncounterDef) -> void:
	if _director.stage == null:
		assert_true(await _begin(def), def.id)
	_director.stage.is_met = true
	_director.stage.ends_at = GameClock.total_minutes()
	_director._watch(sandbox.player)
	assert_true(_director.stage == null or _director.stage.is_settled, "%s is over" % def.id)
	sandbox.player.call(&"place", Vector2(-100000, 0), 1)
	await seconds(1.0)
	assert_null(_director.stage, "%s is cleared away" % def.id)
	assert_eq(_nodes_left(), 0, "%s leaves nobody behind" % def.id)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, def.id)


func test_every_way_in_millrace() -> void:
	await _run_through("millrace")


func test_every_way_in_brennock() -> void:
	await _run_through("brennock")


func test_every_way_in_the_stacks() -> void:
	await _run_through("stacks")


func test_every_way_in_coldwater() -> void:
	await _run_through("coldwater")


func test_every_way_in_the_buffer() -> void:
	await _run_through("buffer")


func test_one_comes_by_itself_and_can_be_talked_to() -> void:
	await _open("millrace")
	var def: EncounterDef = (
		Content.registry(EncounterPicker.KIND).get_def(&"encounter.pedlar") as EncounterDef
	)
	assert_true(await _begin(def))
	_fill_pockets()
	var people: Array[Node] = sandbox.find_children("*", "Npc", true, false)
	assert_eq(people.size(), 1)
	watch_signals(Events.ui)
	assert_true(await bot.use(people[0] as Node2D, 60.0), "the bot walks up and talks")
	assert_signal_emitted(Events.ui, "subtitle_requested")
	assert_true(DialogueStage.current(get_tree()).is_open())


func test_smoke_shows_the_way_to_a_far_one() -> void:
	await _open("millrace")
	var def: EncounterDef = _find(&"encounter.tire_fire")
	watch_signals(Events.ui)
	var road: Vector2 = _director.ground().plan.cell_to_world(_road().get_center())
	sandbox.player.call(&"place", road, 1)
	assert_true(_director.begin(def))
	assert_signal_emitted_with_parameters(
		Events.ui,
		"subtitle_requested",
		[&"", def.smoke["seen_key"], NpcRadio.reading_seconds(def.smoke["seen_key"] as String)]
	)
	var stage: EncounterStage = _director.stage
	assert_gt(Units.to_metres(stage.at.distance_to(road)), 45.0, "farther than the others")
	await seconds(1.0)
	assert_same(_director.stage, stage, "it waits for somebody that far away")
	assert_eq(sandbox.find_children("*", "Npc", true, false).size(), 0, "nobody is there yet")
	assert_eq(sandbox.find_children("*", "EncounterSmoke", true, false).size(), 1)
	sandbox.player.call(&"place", stage.at + Vector2(0, Units.m(30.0)), 1)
	await seconds(1.0)
	assert_eq(sandbox.find_children("*", "Npc", true, false).size(), 1)


func test_a_patrol_walks_and_minds_only_the_foes_of_its_faction() -> void:
	await _open("millrace")
	assert_true(await _begin(_find(&"encounter.road_patrol")))
	var units: Array[HumanUnit] = HumanSystem.current(get_tree()).units()
	assert_eq(units.size(), 2)
	for unit: HumanUnit in units:
		assert_false(unit.is_provoked)
		assert_eq(unit.route.size(), 2)
	Factions.current(get_tree()).change(&"faction.fca", 100)
	assert_false(HumanSystem.current(get_tree()).is_against_player(units[0]))


func test_a_meeting_is_remembered_for_the_next() -> void:
	await _open("millrace")
	var again: EncounterDef = _find(&"encounter.biscuit")
	GameClock.set_time(2, 10.0)
	assert_false(StoryRules.all_met(again.when), "not before the first")
	assert_true(await _begin(_find(&"encounter.late_bus")))
	_director.picker.met[&"encounter.late_bus"] = true
	assert_false(StoryRules.all_met(again.when), "not on the same day")
	GameClock.set_time(3, 11.0)
	assert_true(StoryRules.all_met(again.when))


func _find(id: StringName) -> EncounterDef:
	return Content.registry(EncounterPicker.KIND).get_def(id) as EncounterDef


func test_the_director_waits_for_its_time_and_the_road() -> void:
	await _open("millrace")
	_director.picker.next_at = 0.0
	GameClock.set_time(3, 1.0)
	await seconds(1.0)
	assert_null(_director.stage, "nothing at night")
	GameClock.set_time(3, 12.0)
	_director.picker.next_at = 0.0
	var plan: RegionPlan = sandbox.get(&"plan") as RegionPlan
	var road: Rect2i = _road()
	sandbox.player.call(&"place", plan.cell_to_world(road.get_center()), 1)
	await seconds(2.0)
	assert_not_null(_director.stage)
	var distance: float = _director.stage.at.distance_to(sandbox.player.global_position)
	assert_gt(Units.to_metres(distance), 20.0, "outside the picture")


func _road() -> Rect2i:
	return _director.ground().road_pieces[20]


func test_toll_takers_fight_when_refused() -> void:
	await _open("millrace")
	var def: EncounterDef = (
		Content.registry(EncounterPicker.KIND).get_def(&"encounter.toll") as EncounterDef
	)
	assert_true(await _begin(def))
	_director.stage.turn_people()
	_director.stage.settle()
	await bot.frames(3)
	assert_eq(sandbox.find_children("*", "Npc", true, false).size(), 0)
	assert_eq(HumanSystem.current(get_tree()).units().size(), 2)
	assert_false(_director.stage.is_clear())
