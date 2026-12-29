extends GutTest
## The infected of a region as numbers: nobody appears or vanishes without a reason.

const HUSK: int = 0
const CORNER: Vector2i = Vector2i.ZERO

var _plan: RegionPlan = null
var _population: RegionPopulation = null


func before_each() -> void:
	_plan = RegionGenerator.generate(RegionDef.find(&"region.sandbox.town"), 5)
	_population = _new_population(5)
	_population.populate()


func _new_population(number: int) -> RegionPopulation:
	return RegionPopulation.new(_plan, RegionGenerator.random_for(number, "test"))


func _counts(population: RegionPopulation) -> String:
	return JSON.stringify(population.save_state()["counts"])


func test_drifting_keeps_the_total() -> void:
	var before: String = _counts(_population)
	assert_eq(_population.total(HUSK), 40)
	_population.advance(60.0 * 24.0)
	assert_eq(_population.total(HUSK), 40)
	assert_ne(_counts(_population), before)


func test_time_in_small_pieces_is_the_same_time() -> void:
	var other: RegionPopulation = _new_population(5)
	other.populate()
	_population.advance(120.0)
	for _piece: int in 480:
		other.advance(0.25)
	assert_eq(_counts(other), _counts(_population))


func test_more_of_them_stay_around_the_den() -> void:
	var den: Vector2i = _plan.place(&"location.worldgen.clinic").blocks.position
	var in_den: int = 0
	var steps: int = 300
	for _step: int in steps:
		_population.advance(10.0)
		in_den += _population.count(den, HUSK)
	var even_share: float = steps * 40.0 / (_plan.def.blocks.x * _plan.def.blocks.y)
	assert_gt(float(in_den), even_share * 1.5)


func test_noise_draws_them_for_a_while() -> void:
	var with_noise: int = 0
	var without: int = 0
	for run: int in 20:
		for is_loud: bool in [true, false]:
			var population: RegionPopulation = _new_population(run)
			population.populate()
			for _hour: int in 6:
				if is_loud:
					population.hear(CORNER, 45.0)
				population.advance(10.0)
			if is_loud:
				with_noise += population.count(CORNER, HUSK)
			else:
				without += population.count(CORNER, HUSK)
	assert_gt(with_noise, without * 2)


func test_the_dead_come_back_slowly() -> void:
	var killed: int = 0
	for y: int in _plan.def.blocks.y:
		for x: int in _plan.def.blocks.x:
			while _population.count(Vector2i(x, y), HUSK) > 0 and killed < 20:
				_population.take(Vector2i(x, y), HUSK)
				_population.lose(HUSK)
				killed += 1
	assert_eq(_population.total(HUSK), 20)
	_population.refill()
	assert_eq(_population.total(HUSK), 23, "15 per cent of the missing 20")
	for _day: int in 60:
		_population.refill()
	assert_eq(_population.total(HUSK), 40, "and never more than there were")


func test_one_that_is_a_character_still_counts() -> void:
	var block: Vector2i = CORNER
	while _population.count(block, HUSK) == 0:
		block.x += 1
	var before: int = _population.count(block, HUSK)
	_population.take(block, HUSK)
	assert_eq(_population.count(block, HUSK), before - 1)
	assert_eq(_population.total(HUSK), 40)
	_population.put_back(block, HUSK)
	assert_eq(_population.count(block, HUSK), before)


func test_it_survives_saving() -> void:
	_population.hear(CORNER, 45.0)
	_population.advance(33.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_population.save_state()))
	var loaded: RegionPopulation = _new_population(6)
	assert_true(loaded.load_state(saved))
	assert_eq(_counts(loaded), _counts(_population))
	saved["lure"].pop_back()
	assert_false(_new_population(6).load_state(saved), "the grid has another size")
