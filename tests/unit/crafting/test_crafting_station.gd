extends GutTest
## The queue, the tray and the power of one station.

const BANDAGE: StringName = &"recipe.bandage"
const SHOCK_PLATE: StringName = &"recipe.trap_shock"

var _bench: CraftingStation = null
var _power: HideoutPower = null


func before_each() -> void:
	_bench = CraftingStation.new(&"test", CraftingStation.WORKBENCH)
	_bench.tier = 3
	_power = HideoutPower.new()


func _add(id: StringName) -> RecipeDef:
	_bench.add(RecipeDef.by_id(id))
	return RecipeDef.by_id(id)


func test_work_is_done_in_order_and_one_long_step_can_finish_several() -> void:
	var made: Array[StringName] = []
	_bench.finished.connect(func(recipe: RecipeDef) -> void: made.append(recipe.id))
	var first: RecipeDef = _add(BANDAGE)
	var second: RecipeDef = _add(&"recipe.splint")
	_add(BANDAGE)
	_bench.advance(first.minutes - 1.0)
	assert_eq(made.size(), 0)
	_bench.advance(1.0 + second.minutes + 1.0)
	assert_eq(made, [BANDAGE, &"recipe.splint"] as Array[StringName])
	assert_almost_eq(_bench.minutes_left(), first.minutes - 1.0, 0.001)
	_bench.advance(500.0)
	assert_eq(_bench.tray.size(), 2, "the bandages lie together")
	assert_eq(_bench.tray[0].count, 2)


func test_an_interruption_delays_the_work() -> void:
	var recipe: RecipeDef = _add(BANDAGE)
	_bench.pause_minutes = 3.0
	_bench.advance(recipe.minutes)
	assert_eq(_bench.jobs.size(), 1)
	_bench.advance(3.0)
	assert_eq(_bench.jobs.size(), 0)


func test_high_tiers_need_power_and_draw_it_only_at_work() -> void:
	var recipe: RecipeDef = _add(SHOCK_PLATE)
	_bench.advance(recipe.minutes)
	assert_eq(_bench.jobs[0].done, 0.0, "no generator")
	assert_eq(_bench.standstill(), &"crafting.wait.power")
	_bench.advance(recipe.minutes, _power)
	assert_eq(_bench.jobs[0].done, 0.0, "it is off")
	assert_eq(_bench.standstill(_power), &"crafting.wait.power")
	_power.add_fuel(5.0)
	_power.switch(true)
	_bench.advance(1.0, _power)
	assert_eq(_bench.standstill(_power), &"")
	assert_eq(_power.load_w(), Content.tuning(&"crafting").numbers("bench.watts")[2])
	_bench.advance(recipe.minutes, _power)
	assert_eq(_bench.jobs.size(), 0)
	assert_eq(_power.load_w(), 0.0)


func test_a_generator_at_its_limit_stops_the_work() -> void:
	_power.add_fuel(5.0)
	_power.switch(true)
	_power.connect_load(&"lamps", _power.capacity_w())
	_add(SHOCK_PLATE)
	_bench.advance(500.0, _power)
	assert_eq(_bench.jobs.size(), 1)
	assert_eq(_bench.standstill(_power), &"crafting.wait.overload")


func test_a_cancelled_job_frees_its_power() -> void:
	_power.add_fuel(5.0)
	_power.switch(true)
	_add(SHOCK_PLATE)
	_bench.advance(1.0, _power)
	_bench.remove(0)
	_bench.advance(1.0, _power)
	assert_eq(_power.load_w(), 0.0)


func test_what_can_be_made_where() -> void:
	var hand: CraftingStation = CraftingStation.new(&"h", CraftingStation.HAND)
	var stove: CraftingStation = CraftingStation.new(&"s", CraftingStation.STOVE)
	var bandage: RecipeDef = RecipeDef.by_id(BANDAGE)
	var meal: RecipeDef = RecipeDef.by_id(&"recipe.hot_meal")
	assert_true(hand.offers(bandage))
	assert_true(_bench.offers(bandage))
	assert_false(stove.offers(bandage))
	assert_true(stove.offers(meal))
	assert_false(_bench.offers(meal))
	assert_false(hand.offers(RecipeDef.by_id(SHOCK_PLATE)))


func test_state_survives_json() -> void:
	_bench.hideout_id = &"hideout.test"
	_add(BANDAGE)
	_bench.advance(500.0)
	_add(SHOCK_PLATE)
	_bench.jobs[0].done = 7.5
	var text: String = JSON.stringify(_bench.save_state())
	var copy: CraftingStation = CraftingStation.new(&"test", CraftingStation.WORKBENCH)
	copy.load_state(JSON.parse_string(text) as Dictionary)
	assert_eq(copy.save_state(), _bench.save_state())
	assert_eq(copy.tier, 3)
	assert_eq(copy.jobs[0].done, 7.5)
	assert_eq(copy.tray[0].item_id, &"item.bandage")
