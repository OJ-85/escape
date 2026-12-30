class_name BalanceReport
extends RefCounted
## Plays hundreds of runs on one difficulty and compares them with the bands in
## content/balance/targets.json.

const FOLDER: String = "res://content/balance"

var spec: Dictionary = {}
var targets: Dictionary = {}

var _supply: BalanceSupply = null


func _init() -> void:
	spec = read("run")
	targets = read("targets")
	var regions: Array[String] = []
	for stage: Dictionary in spec["stages"]:
		regions.append(stage["region"] as String)
	_supply = BalanceSupply.new(regions)


static func read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [FOLDER, file]))


## The numbers of a difficulty, over runs with the seeds 1 to `runs`. The bands are for a
## player named there, which is the one played unless `player` names another.
func measure(mode: StringName, runs: int, player: String = "") -> Dictionary[String, float]:
	if player == "":
		player = (targets[String(mode)] as Dictionary)["player"]
	RunMode.current().set_mode(mode)
	_supply.refresh()
	var last_day: int = Content.tuning(&"escape").integer("cauterize.day")
	last_day += CauterizeClock.new().delay(&"balance", _delay())
	var days: Array[float] = []
	var deaths: Array[float] = []
	var firsts: Array[float] = []
	var act1_days: Array[float] = []
	var act1_deaths: Array[float] = []
	var escaped: int = 0
	var bare: int = 0
	var all_days: int = 0
	var found: float = 0.0
	var needed: float = 0.0
	for index: int in runs:
		var run: BalanceRun = BalanceRun.new(spec, _supply, player, index + 1)
		run.play(last_day)
		escaped += int(run.has_escaped)
		if run.has_escaped:
			days.append(run.day - 1)
		deaths.append(run.deaths)
		firsts.append(run.first_death_day if run.deaths > 0 else last_day)
		if not run.stages_done.is_empty():
			act1_days.append(run.stages_done[0].x)
			act1_deaths.append(run.stages_done[0].y)
		bare += run.bare_days
		all_days += run.day
		found += run.found
		needed += run.needed
	RunMode.current().set_mode(RunMode.STANDARD)
	return {
		"escaped": float(escaped) / runs,
		"day_of_escape": _middle(days),
		"deaths": _middle(deaths),
		"first_death_day": _middle(firsts),
		"bare_days": float(bare) / maxi(all_days, 1),
		"supply": found / maxf(needed, 1.0),
		"act1_day": _middle(act1_days),
		"act1_deaths": _middle(act1_deaths),
	}


## What is outside its band, as readable lines.
func faults(mode: StringName, metrics: Dictionary[String, float]) -> PackedStringArray:
	var result: PackedStringArray = []
	var bands: Dictionary = targets[String(mode)]
	for metric: String in bands:
		if metric == "player":
			continue
		var band: Array = bands[metric]
		var value: float = metrics[metric]
		if value < band[0] as float or value > band[1] as float:
			result.append("%s: %s is %.2f, not %s to %s" % [mode, metric, value, band[0], band[1]])
	return result


## Days that the story can win for an average player.
func _delay() -> int:
	return int(spec["delay_days"] as float)


static func _middle(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[roundi((values.size() - 1) / 2.0)]
