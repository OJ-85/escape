class_name BalanceRun
extends RefCounted
## One whole run as numbers, from the first morning to the escape or the strike. It fights
## nothing: what a day and a night cost comes from content/balance/run.json, which was measured
## with bots, and everything that a difficulty changes is read from the tuning of the game.

const FULL: float = 100.0

var random: RandomNumberGenerator = RandomNumberGenerator.new()
var day: int = 1
## Results.
var deaths: int = 0
var first_death_day: int = 0
var has_escaped: bool = false
## Days that began without anything to heal with.
var bare_days: int = 0
## Points of healing found, and points needed.
var found: float = 0.0
var needed: float = 0.0
var viral: float = 0.0
## The day on which each stage was done, and the deaths until then.
var stages_done: Array[Vector2i] = []

var _spec: Dictionary = {}
## How well this one gets along: an entry of `players`.
var _player: Dictionary = {}
var _supply: BalanceSupply = null
var _health: float = FULL
var _medicine: float = 0.0
var _has_relief: bool = false


func _init(spec: Dictionary, supply: BalanceSupply, player: String, run_seed: int) -> void:
	_spec = spec
	_supply = supply
	_player = (spec["players"] as Dictionary)[player]
	random.seed = run_seed


## Plays the run. `last_day` is the evening on which the state burns.
func play(last_day: int) -> void:
	_medicine = _spec["start_medicine"] as float
	for stage: Dictionary in _spec["stages"]:
		var left: float = stage["days"]
		while left > 0.0:
			if day > last_day:
				return
			left -= _play_day(stage)
			if deaths > 0 and RunMode.current().is_one_life():
				return
			day += 1
		stages_done.append(Vector2i(day - 1, deaths))
	has_escaped = day - 1 <= last_day


## Returns how much of a day's work was done.
func _play_day(stage: Dictionary) -> float:
	var region: String = stage["region"]
	bare_days += int(_medicine < _spec["bare_below"] as float)
	var work: float = 1.0
	if _health < _spec["rest_below"] as float:
		# Lies down until well, which takes most of the morning.
		var missing: float = (FULL - _health) / FULL
		var per_hour: float = Content.tuning(&"hideout").number("sleep.healed_per_hour")
		work -= minf(missing / per_hour / (_spec["hours_a_day"] as float), 0.8)
		_health = FULL
	var searched: float = _spec["containers_on_the_way"]
	if _medicine < _spec["wanted_medicine"] as float:
		# Goes out for supplies first, and the story waits.
		searched += _spec["containers_when_short"] as float
		work = maxf(work - (_spec["search_share"] as float), 0.1)
	_find(region, searched)
	var share: float = RunMode.current().damage_taken() / (_spec["measured_at"] as float)
	var harm: float = (stage["day_damage"] as float) * share * _spread(_spec["day_spread"] as float)
	harm *= _player["day_harm"] as float
	if _suffer(harm, _spec["day_reach"] as float):
		# The rest of the day is lost, and so is the night, which is slept off in the bed.
		_die(false)
		return work * random.randf()
	if _is_deadly(stage):
		_die(true)
	return work


func _is_deadly(stage: Dictionary) -> bool:
	var night: Dictionary = stage["night"]
	var pressure: float = pressure_of(stage)
	_has_relief = false
	var strength: float = night["holds"]
	# Whoever has nothing left to heal with holds out for less.
	strength *= lerpf(_spec["bare_strength"] as float, 1.0, minf(_medicine / 60.0, 1.0))
	# The measured homes were in perfect order. After a day outside they rarely are.
	strength *= _player["night_order"] as float
	strength *= _spread(_spec["night_spread"] as float)
	if pressure > strength:
		return true
	var harm: float = (night["damage"] as float) * pressure / strength
	_suffer(harm, INF)
	if Content.tuning(&"hideout").number("sleep.at_night") > 0.0:
		_health = minf(_health + (_spec["night_rest"] as float), FULL)
	return false


## Points of infected that a night sends, times what each blow costs.
func pressure_of(stage: Dictionary) -> float:
	var conditions: NightConditions = NightConditions.create(
		day, StringName(stage["region"] as String), stage["heat"] as float, viral
	)
	var relief: float = Content.tuning(&"progression").number("death.night_relief")
	var budget: float = conditions.budget() * (1.0 - relief if _has_relief else 1.0)
	return budget * RunMode.current().damage_taken() / (_spec["measured_at"] as float)


## Takes harm and heals it again as far as the medicine goes. Returns whether it was too much:
## `reach` is the share of the medicine that can be used in the middle of a fight.
func _suffer(harm: float, reach: float) -> bool:
	needed += harm
	if harm > _health + _medicine * minf(reach, 1.0):
		return true
	_health -= harm
	var used: float = clampf(FULL - _health, 0.0, _medicine)
	_medicine -= used
	_health = maxf(_health + used, 5.0)
	viral = clampf(viral + harm * (_spec["viral_per_damage"] as float), 0.0, 60.0)
	return false


func _find(region: String, containers: float) -> void:
	var points: float = _supply.healing_in(region) * containers
	points *= _spread(_spec["loot_spread"] as float)
	found += points
	_medicine = minf(_medicine + points, _spec["carried_most"] as float)
	var doses: float = _supply.cure_in(region) * containers
	viral = maxf(viral - doses, 0.0)


func _die(at_home: bool) -> void:
	deaths += 1
	if first_death_day == 0:
		first_death_day = day
	var price: TuningTable = Content.tuning(&"progression")
	# Most who fall outside get the backpack back, but not everything in it.
	var lost: float = _spec["lost_outside"]
	if at_home:
		lost = (price.number("death.home.least") + price.number("death.home.most")) / 2.0
		viral += price.number("death.home.viral_load")
	_medicine *= 1.0 - lost
	_health = minf(price.number("death.health_share"), 1.0) * FULL
	_has_relief = true


## A factor around 1.
func _spread(width: float) -> float:
	return exp(random.randfn(0.0, width) - width * width / 2.0)
