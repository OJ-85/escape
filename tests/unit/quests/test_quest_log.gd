extends GutTest
## The quest state machine: stages, branches, limits, repeats and saving.

var quests: QuestLog = null


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	add_child_autofree(Factions.new())
	quests = add_child_autofree(QuestLog.new()) as QuestLog


func _objective(id: String, flag: String, more: Dictionary = {}) -> Dictionary:
	var data: Dictionary = {
		"id": id, "type": "meet", "text_key": "x", "when": [{"if": "flag", "flag": flag}]
	}
	return data.merged(more)


func _quest(id: StringName, stages: Array, more: Dictionary = {}) -> StringName:
	var def: QuestDef = QuestDef.new()
	def.populate({"id": String(id), "title_key": "t", "stages": stages}.merged(more))
	Content.quests.add(def)
	return id


func _raise(flag: StringName) -> void:
	quests.set_flag(flag)
	quests.refresh()


func test_stages_follow_each_other_and_apply_effects() -> void:
	var done: Array = [{"do": "set_flag", "flag": "finished"}]
	var id: StringName = _quest(
		&"quest.test.order",
		[
			{"id": "one", "objectives": [_objective("a", "a"), _objective("b", "b")]},
			{"id": "two", "objectives": [_objective("c", "c")]}
		],
		{"on_complete": done}
	)
	watch_signals(Events.progress)
	assert_eq(quests.state_of(id), QuestLog.AVAILABLE)
	assert_true(quests.start(id))
	assert_false(quests.start(id), "it is already running")
	assert_eq(quests.tracked, id)
	_raise(&"a")
	assert_eq(quests.stage_of(id), &"one", "b is still missing")
	assert_true(quests.is_objective_done(id, &"a"))
	_raise(&"b")
	assert_eq(quests.stage_of(id), &"two")
	assert_true(quests.is_objective_done(id, &"a"), "earlier stages stay done")
	_raise(&"c")
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)
	assert_true(quests.has_flag(&"finished"))
	assert_eq(quests.tracked, &"")
	assert_signal_emitted_with_parameters(
		Events.progress, "quest_changed", [id, QuestLog.COMPLETED]
	)


func test_any_objective_and_a_branch() -> void:
	var fork: Array = [{"to": "left", "when": [{"if": "flag", "flag": "l"}]}, {"to": "end"}]
	var id: StringName = _quest(
		&"quest.test.fork",
		[
			{
				"id": "fork",
				"need": "any",
				"next": fork,
				"objectives": [_objective("l", "l"), _objective("r", "r")]
			},
			{"id": "never", "objectives": [_objective("n", "n")]},
			{"id": "left", "objectives": [_objective("x", "x")]}
		],
		{"repeat_after_hours": 0.0}
	)
	quests.start(id)
	_raise(&"l")
	assert_eq(quests.stage_of(id), &"left")
	_raise(&"x")
	quests.set_flag(&"l", false)
	assert_true(quests.start(id), "it can be repeated")
	_raise(&"r")
	assert_eq(quests.state_of(id), QuestLog.AVAILABLE, "done, and open again")
	assert_eq(quests.active().size(), 0)


func test_an_optional_objective_does_not_hold_the_stage() -> void:
	var bonus: Dictionary = _objective(
		"extra", "e", {"optional": true, "on_done": [{"do": "set_flag", "flag": "bonus"}]}
	)
	var id: StringName = _quest(
		&"quest.test.optional", [{"id": "one", "objectives": [_objective("a", "a"), bonus]}]
	)
	quests.start(id)
	_raise(&"e")
	assert_true(quests.has_flag(&"bonus"))
	assert_eq(quests.state_of(id), QuestLog.ACTIVE)
	_raise(&"a")
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)


func test_requirements_automatic_start_and_cooldown() -> void:
	var id: StringName = _quest(
		&"quest.test.auto",
		[{"id": "one", "objectives": [_objective("a", "a")]}],
		{
			"auto_start": true,
			"repeat_after_hours": 5.0,
			"requires": [{"if": "flag", "flag": "auto"}],
		}
	)
	quests.refresh()
	assert_eq(quests.state_of(id), QuestLog.LOCKED)
	_raise(&"auto")
	assert_eq(quests.state_of(id), QuestLog.ACTIVE)
	_raise(&"a")
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)
	GameClock.advance(4.0 * 60.0)
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)
	GameClock.advance(2.0 * 60.0)
	assert_eq(quests.state_of(id), QuestLog.AVAILABLE)


func test_time_limit_and_failing_conditions() -> void:
	var stage: Array = [{"id": "one", "objectives": [_objective("a", "a")]}]
	var slow: StringName = _quest(&"quest.test.slow", stage, {"limit_hours": 2.0})
	var bad: StringName = _quest(
		&"quest.test.bad", stage, {"fail_when": [{"if": "flag", "flag": "bad"}]}
	)
	quests.start(slow)
	quests.start(bad)
	GameClock.advance(119.0)
	quests.refresh()
	assert_eq(quests.state_of(slow), QuestLog.ACTIVE)
	GameClock.advance(2.0)
	_raise(&"bad")
	assert_eq(quests.state_of(slow), QuestLog.FAILED)
	assert_eq(quests.state_of(bad), QuestLog.FAILED)


func test_effects_that_finish_other_quests_do_not_tangle() -> void:
	var first: StringName = _quest(
		&"quest.test.first",
		[
			{
				"id": "one",
				"objectives": [_objective("a", "a")],
				"on_done":
				[
					{"do": "finish_objective", "quest": "quest.test.second", "objective": "z"},
					{"do": "start_quest", "quest": "quest.test.third"}
				]
			}
		]
	)
	var second: StringName = _quest(
		&"quest.test.second",
		[{"id": "one", "objectives": [_objective("z", "z")]}],
		{"on_complete": [{"do": "fail_quest", "quest": "quest.test.third"}]}
	)
	var third: StringName = _quest(
		&"quest.test.third", [{"id": "one", "objectives": [_objective("q", "q")]}]
	)
	quests.start(first)
	quests.start(second)
	_raise(&"a")
	assert_eq(quests.state_of(first), QuestLog.COMPLETED)
	assert_eq(quests.state_of(second), QuestLog.COMPLETED)
	assert_eq(quests.state_of(third), QuestLog.FAILED)


func test_state_survives_a_save() -> void:
	var id: StringName = _quest(
		&"quest.test.saved",
		[
			{
				"id": "one",
				"objectives":
				[
					{"id": "nights", "type": "survive", "count": 3.0, "text_key": "x"},
					_objective("a", "a")
				]
			}
		]
	)
	quests.start(id)
	Events.world.day_started.emit(2)
	Events.world.day_started.emit(3)
	_raise(&"kept")
	assert_true(Services.save.save_game(&"story"))
	Events.world.day_started.emit(4)
	quests.set_flag(&"later")
	_raise(&"a")
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)
	assert_true(Services.save.load_game(&"story"))
	assert_eq(quests.stage_of(id), &"one")
	assert_eq(quests.progress_of(id).counts[&"nights"], 2)
	assert_true(quests.has_flag(&"kept"))
	assert_false(quests.has_flag(&"later"))
	Events.world.day_started.emit(4)
	assert_true(quests.is_objective_done(id, &"nights"), "it listens again after loading")


func test_a_save_from_before_a_rewrite_still_loads() -> void:
	var id: StringName = _quest(
		&"quest.test.rewritten", [{"id": "one", "objectives": [_objective("a", "a")]}]
	)
	quests.start(id)
	var state: Dictionary = quests.save_state()
	((state["quests"] as Array)[0] as Dictionary)["stage"] = "gone"
	(state["quests"] as Array).append({"id": "quest.test.never_existed"})
	quests.load_state(state)
	assert_eq(quests.stage_of(id), &"one")
	assert_eq(quests.active().size(), 1)


## The first quest asks for the torch, and a player may wear it before the quest gets there.
func test_a_worn_item_counts_as_collected() -> void:
	var player: Node2D = add_child_autofree(Node2D.new()) as Node2D
	player.add_to_group(Groups.PLAYER)
	player.add_to_group(Groups.ENTITY)
	var carried: InventoryComponent = InventoryComponent.new()
	player.add_child(carried)
	carried.give(ItemStack.create(&"item.torch"))
	for grid: ItemGrid in [carried.hotbar, carried.backpack]:
		for index: int in grid.size():
			if grid.at(index) != null:
				carried.equip(grid, index)
	assert_not_null(carried.worn(&"light"), "the torch is on")
	var goal: Dictionary = {"id": "light", "type": "collect", "text_key": "x", "item": "item.torch"}
	var id: StringName = _quest(&"quest.test.worn", [{"id": "one", "objectives": [goal]}])
	quests.start(id)
	quests.refresh()
	assert_eq(quests.state_of(id), QuestLog.COMPLETED)


func test_an_objective_with_places_is_at_one_of_them_for_the_whole_run() -> void:
	var usual: int = Rng.run_seed
	var here: Dictionary = {"text_key": "here", "at": "location.a"}
	var there: Dictionary = {"text_key": "there", "at": "location.b"}
	var id: StringName = _quest(
		&"quest.test.places",
		[{"id": "one", "objectives": [{"id": "a", "type": "meet", "places": [here, there]}]}]
	)
	var def: QuestDef = Content.quests.get_def(id) as QuestDef
	var seen: Dictionary[StringName, bool] = {}
	for run: int in 20:
		Rng.seed_run(run)
		var place: StringName = def.place_of(&"a")
		seen[place] = true
		Rng.stream(&"quests").randi()
		assert_eq(def.objectives(&"one")[0]["at"], String(place), "it stays there")
		var rule: Dictionary = {
			"if": "placed", "quest": String(id), "objective": "a", "at": String(place)
		}
		assert_true(StoryRules.is_met(rule))
	assert_eq(seen.size(), 2, "runs differ")
	Rng.seed_run(usual)
