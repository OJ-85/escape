extends GutTest
## Factors on tuning values from several sources at once.

const ZONE: String = "loot.lock.zone"

var _rules: RunRules = null
var _plain: float = 0.0


func before_each() -> void:
	_rules = RunRules.current()
	_plain = _zone()


func after_each() -> void:
	for source: StringName in [&"one", &"two"]:
		_rules.set_factors(source, {})


func _zone() -> float:
	return Content.tuning(&"loot").number("lock.zone")


func test_sources_multiply_and_can_be_taken_back_in_any_order() -> void:
	_rules.set_factors(&"one", {ZONE: 2.0})
	_rules.set_factors(&"two", {ZONE: 1.5})
	assert_almost_eq(_zone(), _plain * 3.0, 0.0001)
	_rules.set_factors(&"one", {})
	assert_almost_eq(_zone(), _plain * 1.5, 0.0001)
	_rules.set_factors(&"two", {})
	assert_almost_eq(_zone(), _plain, 0.0001)


func test_a_new_set_replaces_the_old_one() -> void:
	_rules.set_factors(&"one", {ZONE: 2.0})
	_rules.set_factors(&"one", {"loot.abundance": 0.5})
	assert_almost_eq(_zone(), _plain, 0.0001)
