extends GutTest
## Holds the difficulties to the bands in content/balance/targets.json. A change to loot, damage,
## nights or the deadline that breaks the balance of a whole run fails here. How to find out what
## to do about it is in docs/features/balance.md.

const RUNS: int = 200

var _report: BalanceReport = null


func before_all() -> void:
	_report = BalanceReport.new()


func after_each() -> void:
	RunMode.current().set_mode(RunMode.STANDARD)


func test_every_difficulty_stays_inside_its_bands() -> void:
	for mode: StringName in RunMode.MODES:
		var faults: PackedStringArray = _report.faults(mode, _report.measure(mode, RUNS))
		assert_eq(faults, PackedStringArray(), mode)


func test_the_same_seeds_give_the_same_numbers() -> void:
	assert_eq(_report.measure(&"harsh", 20), _report.measure(&"harsh", 20))


func test_supplies_follow_the_maps_and_the_difficulty() -> void:
	var supply: BalanceSupply = BalanceSupply.new(["millrace", "buffer"] as Array[String])
	assert_gt(supply.containers_in("millrace"), 150)
	var plain: float = supply.healing_in("millrace")
	assert_gt(plain, supply.healing_in("buffer"), "scarcer toward the Line")
	RunMode.current().set_mode(&"harsh")
	supply.refresh()
	assert_lt(supply.healing_in("millrace"), plain)


func test_the_nights_name_things_that_exist() -> void:
	var nights: Dictionary = BalanceReport.read("nights")
	for id: String in nights:
		var night: Dictionary = nights[id]
		var items: Array = [night["melee"]] + (night["wear"] as Array)
		if night["gun"] != "":
			items.append(night["gun"])
		for item: String in items:
			assert_true(Content.items.has(StringName("item." + item)), "%s: %s" % [id, item])
		var map: String = "res://content/locations/%s/%s.map" % [night["region"], night["home"]]
		assert_true(FileAccess.file_exists(map), map)
	for stage: Dictionary in _report.spec["stages"]:
		assert_true(Content.registry(&"regions").has(StringName("region." + stage["region"])))
