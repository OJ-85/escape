extends ScenarioTest
## Every spot of a side story can be walked to, and every story ends, whatever is answered.

const RUNS: int = 60
const MOST_TALKS: int = 40
const ITEMS: Array[StringName] = [
	&"item.electronics", &"item.tape", &"item.cloth", &"item.fuel", &"item.canned_food"
]
## Runs in which every place that the stories and jobs of a region use stands.
const SEEDS: Dictionary[String, int] = {"buffer": 260}

var _empty_bag: Dictionary = {}
var _empty_story: Dictionary = {}
var _taken: Dictionary[String, bool] = {}


func _open(region: String) -> void:
	sandbox = Bot.load_sandbox("side")
	sandbox.set(&"region_id", StringName("region." + region))
	sandbox.run_seed = SEEDS.get(region, sandbox.run_seed)
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	HealthComponent.of(sandbox.player).invulnerable = true
	await wait_physics_frames(3)
	SideSystem.current(get_tree()).furnish_all()
	_empty_bag = InventoryComponent.of(sandbox.player).save_state()
	_empty_story = QuestLog.current(get_tree()).save_state()


func _spots(region: String) -> Array[SideSpotDef]:
	var result: Array[SideSpotDef] = []
	for each: ContentDef in Content.registry(SideSystem.KIND).all():
		if String((each as SideSpotDef).location).get_slice(".", 1) == region:
			result.append(each as SideSpotDef)
	return result


func _location(id: StringName) -> MapLocation:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == id:
			return node as MapLocation
	return null


## Loads each place in turn and looks for a way from its exits to the spot.
func _check_ways(region: String) -> void:
	var by_place: Dictionary[StringName, Array] = {}
	for spot: SideSpotDef in _spots(region):
		by_place.get_or_add(spot.location, []).append(spot)
	for id: StringName in by_place:
		var location: MapLocation = _location(id)
		assert_not_null(location, id)
		var middle: Vector2 = location.bounds().get_center()
		sandbox.player.call(&"place", middle, Layers.Level.STREET)
		WorldStreamer.current(get_tree()).load_now(middle)
		_clear_infected()
		await bot.navigation_settled()
		for spot: SideSpotDef in by_place[id]:
			var at: Vector2 = location.cell_to_world(spot.cell)
			assert_true(_is_reached(location, at), "%s can be walked to" % spot.id)
			assert_eq(_others_near(at), 0, "%s has its place to itself" % spot.id)


## The player is moved about here, and whoever hunts them would have to follow.
func _clear_infected() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()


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


## Other things to use so close by that the prompt could mean either.
func _others_near(at: Vector2) -> int:
	var count: int = 0
	for node: Node in sandbox.find_children("*", "Interactable", true, false):
		var gap: float = (node as Node2D).global_position.distance_to(at)
		if gap < Units.m(0.6) and gap > 1.0:
			count += 1
	return count


## What a side story offers now: things to look at, and people with something to say.
func _offers(story: String, spots: Array[SideSpotDef]) -> Array[DialogueDef]:
	var talks: ContentRegistry = Content.registry(DialogueDef.KIND)
	var result: Array[DialogueDef] = []
	for spot: SideSpotDef in spots:
		if String(spot.dialogue).begins_with("dialogue.side." + story):
			if StoryRules.all_met(spot.when):
				result.append(talks.get_def(spot.dialogue) as DialogueDef)
	for each: ContentDef in talks.all():
		var talk: DialogueDef = each as DialogueDef
		if String(talk.id).begins_with("dialogue.side." + story) and not talk.when.is_empty():
			if StoryRules.all_met(talk.when):
				result.append(talk)
	return result


func _talk(def: DialogueDef, random: RandomNumberGenerator) -> void:
	var runner: DialogueRunner = DialogueRunner.new()
	runner.begin(def)
	for _step: int in 60:
		if runner.is_over:
			return
		if runner.choices.is_empty():
			runner.advance()
			continue
		var index: int = random.randi() % runner.choices.size()
		_taken[runner.choices[index]["text_key"] as String] = true
		runner.choose(index)
	fail_test("%s does not end" % def.id)


func _play_all(region: String) -> void:
	await _open(region)
	await _check_ways(region)
	var log_of_quests: QuestLog = QuestLog.current(get_tree())
	var spots: Array[SideSpotDef] = _spots(region)
	for each: ContentDef in Content.quests.all():
		if each.origin.get_file() != region + ".json" or "side" not in each.origin.get_base_dir():
			continue
		var story: String = String(each.id).get_slice(".", 2)
		for run: int in RUNS:
			log_of_quests.load_state(_empty_story.duplicate(true))
			_play(each.id, story, spots, run)
			await wait_physics_frames(1)
		_check_choices(story)


func _play(id: StringName, story: String, spots: Array[SideSpotDef], run: int) -> void:
	var quests: QuestLog = QuestLog.current(get_tree())
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = run
	for _talk_index: int in MOST_TALKS:
		_fill_pockets()
		quests.refresh()
		var offers: Array[DialogueDef] = _offers(story, spots)
		if quests.state_of(id) == QuestLog.COMPLETED:
			assert_eq(offers.size(), 0, "%s is over in run %d" % [id, run])
			return
		if offers.is_empty():
			break
		_talk(offers[random.randi() % offers.size()], random)
	fail_test("%s is stuck at %s in run %d" % [id, quests.stage_of(id), run])


func _fill_pockets() -> void:
	var bag: InventoryComponent = InventoryComponent.of(sandbox.player)
	bag.load_state(_empty_bag.duplicate(true))
	for item: StringName in ITEMS:
		if bag.count_of(item) < 3:
			bag.give(ItemStack.create(item, 3))


## No answer is written for nobody.
func _check_choices(story: String) -> void:
	for each: ContentDef in Content.registry(DialogueDef.KIND).all():
		if not String(each.id).begins_with("dialogue.side." + story):
			continue
		for node: Dictionary in (each as DialogueDef).nodes:
			for choice: Dictionary in node.get("choices", []):
				var key: String = choice["text_key"]
				assert_true(_taken.has(key), "%s can be chosen" % key)


func test_stories_of_millrace() -> void:
	await _play_all("millrace")


func test_stories_of_brennock() -> void:
	await _play_all("brennock")


func test_stories_of_the_stacks() -> void:
	await _play_all("stacks")


func test_stories_of_coldwater() -> void:
	await _play_all("coldwater")


func test_stories_of_the_buffer() -> void:
	await _play_all("buffer")


func test_one_begins_by_walking_up_to_it() -> void:
	await _open("stacks")
	var spot: EncounterSpot = (
		sandbox.find_children("chalk_marks_cat", "", true, false)[0] as EncounterSpot
	)
	var location: MapLocation = _location(&"location.stacks.signal_box")
	var near: Vector2 = location.cell_to_world(Vector2i(20, 13))
	sandbox.player.call(&"place", near, Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(near)
	await bot.navigation_settled()
	_clear_infected()
	assert_true(await bot.use(spot, 30.0))
	assert_true(DialogueStage.current(get_tree()).is_open())
