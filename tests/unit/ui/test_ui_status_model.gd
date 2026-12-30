extends GutTest
## When the status tag shows, and how lost health trails behind.

const AUTO: StringName = &"auto"

var _model: UiStatusModel = null
var _tuning: TuningTable = Content.tuning(&"ui")


func before_each() -> void:
	_model = UiStatusModel.new()
	_model.start(1.0, 1.0, 0.1)


func test_hidden_until_something_changes() -> void:
	assert_false(_model.is_wanted(AUTO))
	_model.update(1.0, 1.0, 0.102)
	assert_false(_model.is_wanted(AUTO), "less than a percent is not news")
	_model.update(1.0, 0.9, 0.102)
	assert_true(_model.is_wanted(AUTO))
	_model.advance(_tuning.number("status_tag.linger_seconds") + 0.1, AUTO)
	assert_false(_model.is_wanted(AUTO))


func test_stays_while_something_is_critical() -> void:
	_model.update(0.2, 1.0, 0.1)
	_model.advance(60.0, AUTO)
	assert_true(_model.is_wanted(AUTO))
	_model.start(1.0, 1.0, 0.8)
	assert_true(_model.is_wanted(AUTO))


func test_the_player_can_choose() -> void:
	assert_true(_model.is_wanted(UiStatusModel.MODE_ALWAYS))
	_model.update(0.1, 0.1, 0.9)
	assert_false(_model.is_wanted(UiStatusModel.MODE_NEVER))


func test_lost_health_trails_and_healing_does_not() -> void:
	_model.update(0.5, 1.0, 0.1)
	_model.advance(0.1, AUTO)
	assert_eq(_model.trail, 1.0, "waits a moment")
	_model.advance(_tuning.number("status_tag.loss_delay_seconds"), AUTO)
	assert_between(_model.trail, 0.5, 0.95)
	_model.advance(5.0, AUTO)
	assert_eq(_model.trail, 0.5)
	_model.update(0.8, 1.0, 0.1)
	_model.advance(0.01, AUTO)
	assert_eq(_model.trail, 0.8)


func test_a_refused_attack_wakes_the_tag_and_fades() -> void:
	assert_false(_model.is_wanted(AUTO))
	_model.refuse()
	assert_true(_model.is_wanted(AUTO))
	_model.advance(_tuning.number("status_tag.refusal_seconds") * 0.5, AUTO)
	assert_almost_eq(_model.refusal, 0.5, 0.01)
	_model.advance(1.0, AUTO)
	assert_eq(_model.refusal, 0.0)
