extends GutTest
## Difficulty modes: what they change, and that they stay with their run.

var _mode: RunMode = null


func before_each() -> void:
	_mode = RunMode.current()


func after_each() -> void:
	_mode.next_id = RunMode.STANDARD
	_mode.next_open_clock = false
	_mode.set_mode(RunMode.STANDARD)


func _budget() -> float:
	return Content.tuning(&"director").number("budget.first_night")


func test_modes_scale_the_game_and_standard_does_not() -> void:
	var plain: float = _budget()
	var usual: float = _mode.damage_taken()
	_mode.set_mode(&"harsh")
	assert_gt(_budget(), plain)
	assert_gt(_mode.damage_taken(), 1.0)
	assert_gt(_mode.damage_taken(), usual)
	_mode.set_mode(&"story")
	assert_lt(_budget(), plain)
	assert_lt(_mode.damage_taken(), usual)
	_mode.set_mode(&"standard")
	assert_almost_eq(_budget(), plain, 0.0001)
	assert_eq(_mode.damage_taken(), usual)


func test_harsh_has_rules_of_its_own() -> void:
	var trader: TraderDef = (
		Content.registry(&"traders").get_def(&"trader.buffer.doyle") as TraderDef
	)
	var plain: float = trader.minutes_between_deliveries()
	var waves: int = _waves()
	_mode.set_mode(&"harsh")
	assert_eq(Content.tuning(&"hideout").number("sleep.at_night"), 0.0)
	assert_eq(_waves(), waves + 1)
	assert_almost_eq(trader.minutes_between_deliveries(), plain * 1.5, 0.01)
	var clock: CauterizeClock = CauterizeClock.new()
	assert_eq(clock.delay(&"test", 6), 3)
	assert_true(_mode.keeps_death())


func _waves() -> int:
	return Content.tuning(&"director").integer("waves.first_night")


func test_only_one_life_is_final() -> void:
	for id: StringName in RunMode.MODES:
		_mode.set_mode(id)
		assert_eq(_mode.is_one_life(), id == &"one_life", id)
		assert_ne(Localization.text(StringName("progression.mode." + id)), "")


func test_a_new_game_takes_the_choice_and_a_save_keeps_it() -> void:
	_mode.next_id = &"harsh"
	_mode.next_open_clock = true
	Events.app.new_game_started.emit(1)
	assert_eq(_mode.id, &"harsh")
	assert_true(StoryRules.is_met({"if": "mode", "mode": "harsh"}))
	assert_true(StoryRules.is_met({"if": "open_clock"}))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_mode.save_state()))
	Events.app.flow_changed.emit(&"menu", &"loading")
	assert_eq(_mode.id, &"standard", "an old save without a mode")
	assert_false(StoryRules.is_met({"if": "open_clock"}))
	_mode.load_state(saved)
	assert_eq(_mode.id, &"harsh")
	assert_true(_mode.has_open_clock)


func test_an_open_clock_stops_the_deadline() -> void:
	var clock: CauterizeClock = CauterizeClock.new()
	assert_true(clock.is_running())
	_mode.set_mode(&"harsh", true)
	assert_false(clock.is_running())
	_mode.set_mode(&"harsh")
	assert_true(clock.is_running())
