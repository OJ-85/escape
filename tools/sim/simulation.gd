class_name Simulation
extends RefCounted
## Plays many days of one seeded run at full speed and collects numbers for balancing.

const MODELS_ROOT: String = "res://tests/scenario"
const HOURS: int = 24

var bot: Bot = null
var sandbox: Sandbox = null
var run_seed: int = 1
## How well the bot fights, from 0 to 1.
var skill: float = 0.5
## One dictionary for each day: seed, day, then "<model>.<metric>".
var rows: Array[Dictionary] = []

var _models: Dictionary[String, SimModel] = {}


## Every model by name, with the path of its script.
static func all_models() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for feature: String in DirAccess.get_directories_at(MODELS_ROOT):
		var folder: String = MODELS_ROOT.path_join(feature)
		for file: String in DirAccess.get_files_at(folder):
			if file.begins_with("sim_") and file.get_extension() == "gd":
				result[file.get_basename().trim_prefix("sim_")] = folder.path_join(file)
	return result


## Opens the world below `host` and plays. With no names, plays every model.
func run(host: Node, sandbox_name: String, days: int, names: PackedStringArray = []) -> void:
	sandbox = Bot.load_sandbox(sandbox_name)
	sandbox.run_seed = run_seed
	sandbox.clock_running = false
	sandbox.start_hour = 6.0
	host.add_child(sandbox)
	bot = Bot.new(host.get_tree())
	await bot.navigation_settled()
	var known: Dictionary[String, String] = all_models()
	for name: String in known:
		if names.is_empty() or name in names:
			var model: SimModel = (load(known[name]) as GDScript).new() as SimModel
			model.simulation = self
			_models[name] = model
			model.begin()
	for _day: int in days:
		await _play_day()
	_models.clear()
	Bot.let_go()
	sandbox.free()


func _play_day() -> void:
	var row: Dictionary = {"seed": run_seed, "day": GameClock.day()}
	for _hour: int in HOURS:
		for name: String in _models:
			@warning_ignore("redundant_await")
			await _models[name].on_hour(roundi(GameClock.hour()) % HOURS)
		# The last step ends at dawn, so measure the day first.
		if _hour == HOURS - 1:
			_measure(row)
		GameClock.advance(60.0)
		await bot.frames(1)
	rows.append(row)


func _measure(row: Dictionary) -> void:
	for name: String in _models:
		var metrics: Dictionary[String, Variant] = _models[name].end_day()
		for metric: String in metrics:
			row["%s.%s" % [name, metric]] = metrics[metric]
