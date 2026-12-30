class_name ReplayArchive
extends RefCounted
## The runs that are over, and the best of every way out on every difficulty. Kept beside the
## saves, with the same protection against damage, so that deleting a run does not touch it.

const ROUTES: String = "routes"
const RUNS: String = "runs"

## Tests change it.
var path: String = "user://runs.save"

## The newest first.
var _runs: Array[ReplayRun] = []
## By ending and mode: {"times", "day", "plus"}. Goes on when old runs are forgotten.
var _routes: Dictionary = {}


## Something missing or damaged means that nothing is known yet, never a failed start.
func load_file() -> void:
	_runs.clear()
	_routes = {}
	var file: SaveFile = SaveFile.read(path)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.content)
	if not data is Dictionary or not (data as Dictionary).has_all([RUNS, ROUTES]):
		return
	_routes = (data as Dictionary)[ROUTES] as Dictionary
	for run: Dictionary in (data as Dictionary)[RUNS]:
		_runs.append(ReplayRun.from_dict(run))


func add(run: ReplayRun) -> void:
	_runs.push_front(run)
	while _runs.size() > Content.tuning(&"replay").integer("archive.runs"):
		_forget_one()
	var modes: Dictionary = _routes.get_or_add(String(run.ending), {})
	var best: Dictionary = modes.get_or_add(
		String(run.mode), {"times": 0, "day": run.day, "plus": run.plus}
	)
	best["times"] = int(best["times"] as float) + 1
	best["day"] = mini(int(best["day"] as float), run.day)
	best["plus"] = maxi(int(best["plus"] as float), run.plus)
	var text: String = JSON.stringify(
		{
			RUNS: _runs.map(func(each: ReplayRun) -> Dictionary: return each.to_dict()),
			ROUTES: _routes
		}
	)
	if not SaveFile.write(path, {}, text):
		push_warning("The finished runs could not be written to %s" % path)


func runs() -> Array[ReplayRun]:
	return _runs.duplicate()


## Those that a New Game Plus can start from, the newest first.
func escapes() -> Array[ReplayRun]:
	return _runs.filter(func(run: ReplayRun) -> bool: return run.has_escaped())


func times(ending: StringName, mode: StringName) -> int:
	return _best(ending, mode, "times")


func times_in_all(ending: StringName) -> int:
	var sum: int = 0
	for mode: String in _routes.get(String(ending), {}):
		sum += times(ending, StringName(mode))
	return sum


## The earliest day of an ending on a difficulty, or 0.
func best_day(ending: StringName, mode: StringName) -> int:
	return _best(ending, mode, "day")


## The highest step of New Game Plus of an ending on a difficulty.
func best_plus(ending: StringName, mode: StringName) -> int:
	return _best(ending, mode, "plus")


func _best(ending: StringName, mode: StringName, key: String) -> int:
	var modes: Dictionary = _routes.get(String(ending), {})
	return int((modes.get(String(mode), {}) as Dictionary).get(key, 0.0) as float)


## The oldest, but an escape only when there is nothing else, because its skills can be used.
func _forget_one() -> void:
	for index: int in range(_runs.size() - 1, 0, -1):
		if not _runs[index].has_escaped():
			_runs.remove_at(index)
			return
	_runs.pop_back()
