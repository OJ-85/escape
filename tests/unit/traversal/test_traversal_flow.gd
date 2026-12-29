extends GutTest
## Flow follows the numbers in content/tuning/traversal.json.

var _tuning: TuningTable = Content.tuning(&"traversal")
var _flow: TraversalFlow = null


func before_each() -> void:
	_flow = TraversalFlow.new()


func after_each() -> void:
	_tuning.clear_overrides()


## Alternates two moves that are worth one point each.
func _chain(moves: int) -> void:
	for index: int in moves:
		_flow.add(TraversalMove.VAULT if index % 2 == 0 else TraversalMove.CLIMB)


func test_tiers_match_the_data_file() -> void:
	watch_signals(_flow)
	var tiers: Array[float] = _tuning.numbers("flow.tiers")
	assert_eq(tiers.size(), 3)
	var reached: int = 0
	for index: int in int(tiers[2]):
		_flow.add(TraversalMove.VAULT if index % 2 == 0 else TraversalMove.CLIMB)
		if reached < 3 and _flow.points >= tiers[reached]:
			reached += 1
		assert_eq(_flow.tier, reached, "%s points" % _flow.points)
	assert_eq(_flow.tier, 3)
	assert_signal_emit_count(_flow, "tier_changed", 3)


func test_every_move_has_points() -> void:
	for move: StringName in [
		TraversalMove.VAULT,
		TraversalMove.JUMP,
		TraversalMove.SLIDE,
		TraversalMove.CLIMB,
		TraversalMove.MANTLE,
		TraversalMove.ZIPLINE,
		TraversalMove.DROP,
		TraversalMove.ROLL,
		TraversalMove.GRAPPLE
	]:
		_flow.reset()
		_flow.add(move)
		assert_eq(_flow.points, _tuning.number("flow.points.%s" % move), move)


func test_each_tier_cuts_stamina_by_a_tenth() -> void:
	assert_eq(_flow.stamina_factor(), 1.0)
	_chain(9)
	assert_almost_eq(_flow.stamina_factor(), 0.7, 0.0001)


func test_repeating_a_move_counts_less() -> void:
	_flow.add(TraversalMove.VAULT)
	_flow.add(TraversalMove.VAULT)
	assert_eq(_flow.points, 1.0 + _tuning.number("flow.repeat_share"))


func test_flow_raises_experience() -> void:
	var first: float = _flow.add(TraversalMove.VAULT)
	assert_eq(first, _tuning.number("flow.experience_per_point"))
	_chain(8)
	_flow.add(TraversalMove.CLIMB)
	var last: float = _flow.add(TraversalMove.VAULT)
	var bonus: float = _tuning.number("flow.experience_bonus_per_tier") * 3.0
	assert_almost_eq(last, first * (1.0 + bonus), 0.0001)


func test_it_ends_when_the_next_move_takes_too_long() -> void:
	_chain(2)
	_flow.step(_tuning.number("flow.window_seconds") - 0.1, 5.0)
	assert_eq(_flow.tier, 1)
	_flow.step(0.2, 5.0)
	assert_eq(_flow.tier, 0)
	assert_eq(_flow.points, 0.0)


func test_it_ends_when_the_player_stops() -> void:
	_chain(2)
	_flow.step(_tuning.number("flow.stop_seconds") * 0.6, 0.0)
	_flow.step(0.1, 5.0)
	_flow.step(_tuning.number("flow.stop_seconds") * 0.6, 0.0)
	assert_eq(_flow.tier, 1, "a short pause is forgiven")
	_flow.step(_tuning.number("flow.stop_seconds"), 0.0)
	assert_eq(_flow.tier, 0)
