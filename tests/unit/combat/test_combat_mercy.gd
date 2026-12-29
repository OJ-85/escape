extends GutTest
## A crowd cannot kill the player within a second.

var _fighter: CombatFixture.Mover = null
var _health: HealthComponent = null
var _mercy: CombatMercy = null


func before_each() -> void:
	_fighter = CombatFixture.fighter(&"player")
	add_child_autofree(_fighter)
	_mercy = CombatMercy.new()
	_fighter.add_child(_mercy)
	_health = HealthComponent.of(_fighter)


func _blow(amount: float, team: StringName = CombatMercy.TEAM) -> float:
	return _health.apply_damage(DamageInfo.create(amount, DamageInfo.BLUNT, null, team))


func test_a_second_blow_right_after_does_nothing() -> void:
	assert_eq(_blow(17.0), 17.0)
	assert_eq(_blow(17.0), 0.0)
	for _frame: int in 60:
		_mercy._physics_process(1.0 / 60.0)
	assert_eq(_blow(17.0), 17.0, "it does not last")


func test_heavier_blows_and_other_harm_still_count() -> void:
	_blow(17.0)
	assert_eq(_blow(30.0), 30.0)
	assert_eq(_blow(5.0, &"fca"), 5.0)


func test_a_scratch_gives_no_rest() -> void:
	_blow(2.0)
	assert_eq(_blow(17.0), 17.0)
