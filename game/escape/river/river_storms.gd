class_name RiverStorms
extends RefCounted
## Which nights the river is loud: one in every few days, chosen by the seed of the run. The
## barometer can tell it ahead, so waiting for a storm is a plan and not a gamble.


static func is_storm(day: int) -> bool:
	var period: int = _period()
	var index: int = floori((day - 1) / float(period))
	var random: RandomNumberGenerator = Rng.fixed(&"river.storms", StringName(str(index)))
	return posmod(day - 1, period) == random.randi_range(0, period - 1)


## Days until the next storm, 0 for tonight.
static func days_until(day: int) -> int:
	var days: int = 0
	while not is_storm(day + days):
		days += 1
	return days


static func _period() -> int:
	return maxi(Content.tuning(&"river").integer("storm.period_days"), 1)
