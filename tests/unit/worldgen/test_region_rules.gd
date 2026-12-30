extends GutTest
## `place_stands`, for quests that need a place which only some runs have.

const REGION: StringName = &"region.sandbox.town"
const MILLRACE: StringName = &"region.millrace"

var _service: RegionService = null
var _seed_before: int = 0


func before_each() -> void:
	_service = RegionService.current()
	_seed_before = Rng.run_seed
	_service.reset()


func after_each() -> void:
	Rng.run_seed = _seed_before
	_service.reset()


func _stands(place: String) -> bool:
	return StoryRules.is_met({"if": "place_stands", "location": place})


func test_it_follows_the_layout_of_the_run() -> void:
	var differs: Dictionary[bool, bool] = {}
	for run_seed: int in 6:
		Rng.run_seed = run_seed
		var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(MILLRACE), run_seed)
		for place: String in RegionDef.find(MILLRACE).sites["pool"]:
			var stands: bool = plan.place(StringName(place)) != null
			assert_eq(_stands(place), stands, "%s with seed %d" % [place, run_seed])
			differs[stands] = true
	assert_eq(differs.size(), 2, "some stand and some do not")


func test_a_saved_layout_counts_and_is_not_changed_by_asking() -> void:
	Rng.run_seed = 3
	_service.plan_of(MILLRACE)
	var state: Dictionary = _service.save_state()
	var saved: Dictionary = state["plans"][String(MILLRACE)]
	var gone: String = (saved["places"] as Array).pop_back()[0]
	saved["layout"] = 0
	_service.load_state(state)
	assert_false(_stands(gone))
	assert_eq(_service.save_state()["plans"][String(MILLRACE)], saved)


func test_a_quest_whose_place_is_gone_can_be_taken_again() -> void:
	GameClock.reset()
	add_child_autofree(Factions.new())
	var quests: QuestLog = add_child_autofree(QuestLog.new()) as QuestLog
	Rng.run_seed = 3
	_service.plan_of(MILLRACE)
	for place: String in ["location.millrace.firehouse", "location.millrace.nowhere"]:
		var def: QuestDef = QuestDef.new()
		var goal: Dictionary = {
			"id": "go", "type": "reach", "location": place, "text_key": "x", "count": 1
		}
		var id: String = "quest.test." + place.get_slice(".", 2)
		def.populate({"id": id, "title_key": "t", "stages": [{"id": "go", "objectives": [goal]}]})
		Content.quests.add(def)
		quests.start(StringName(id), true)
	quests.load_state(quests.save_state())
	assert_eq(quests.state_of(&"quest.test.firehouse"), QuestLog.ACTIVE)
	assert_eq(quests.state_of(&"quest.test.nowhere"), QuestLog.AVAILABLE)
