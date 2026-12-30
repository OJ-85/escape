extends Node
## Command line front of a whole run, from the first morning to an ending. Use it through
## tests/fullrun/run.sh.

const FOLDER: String = "user://full_run"
const SLOT: StringName = &"slot_1"
const DEFAULTS: Dictionary[String, String] = {
	"seed": "1",
	"route": "paper",
	"skill": "0.6",
	"mode": "standard",
	"unhurt": "no",
	"from": "",
	"soak": "",
	"checkpoints": "",
	"out": ""
}

var _options: Dictionary[String, String] = DEFAULTS.duplicate()
var _me: FullRunBot = null
var _log: PlaythroughLog = null
var _has_noted: Dictionary[String, bool] = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not DEFAULTS.has(parts[0]):
			printerr("Unknown option %s. Known: %s" % [argument, ", ".join(DEFAULTS.keys())])
			get_tree().quit(2)
			return
		_options[parts[0]] = parts[1]
	(Services.save as SaveFiles).folder = FOLDER
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	# Nobody looks, so the rays that only draw the edge of the view are a waste of time.
	Content.tuning(&"senses").override("sight.cone_rays", 2)
	Content.tuning(&"senses").override("sight.near_rays", 1)
	# The flow frees the current scene, which must not be this one.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	_log = PlaythroughLog.new()
	Events.app.flow_changed.connect(_on_flow_changed)
	Events.world.day_started.connect(_note_memory)
	if not await _open():
		get_tree().quit(2)
		return
	await _play()
	_report()


func _open() -> bool:
	var flow: FlowService = Services.other(&"flow") as FlowService
	if _options["from"] == "":
		RunMode.current().next_id = StringName(_options["mode"])
		await flow.new_game(SLOT, _options["seed"].to_int())
		return true
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: String = "%s.save" % SaveFiles.autosave_of(SLOT)
	if DirAccess.copy_absolute(_options["from"], FOLDER.path_join(file)) != OK:
		printerr("Cannot read %s" % _options["from"])
		return false
	await flow.load_save(SaveFiles.autosave_of(SLOT))
	return GameFlow.state == GameFlow.State.PLAYING


func _play() -> void:
	_me = FullRunBot.new(get_tree(), _log, _options["skill"].to_float())
	_protect()
	var run: FullRunMain = FullRunMain.new(_me, _log)
	if _options["soak"] != "":
		await run.wander(_options["soak"].to_int())
		return
	run.note_checkpoint = _note_checkpoint
	var route: FullRunRoute = _create_route(run)
	var done: String = _options["from"].get_file().get_basename().get_slice("-", 0)
	if done == "":
		await run.play()
		if _log.problem != "":
			return
		await run.settle_in()
		_note_checkpoint("act1")
	await run.play_on(route, done)


func _create_route(run: FullRunMain) -> FullRunRoute:
	match _options["route"]:
		"river":
			return FullRunRiver.new(run, _me)
		"signal":
			return FullRunSignal.new(run, _me)
		"under":
			return FullRunUnder.new(run, _me)
		"air":
			return FullRunAir.new(run, _me)
	return FullRunPaper.new(run, _me)


## The player is a new one after every journey.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	_protect.call_deferred()


func _protect() -> void:
	if _options["unhurt"] == "yes" and _me != null and is_instance_valid(_me.player()):
		HealthComponent.of(_me.player()).invulnerable = true


## Keeps a copy of the run as it is now, which `--from` opens.
func _note_checkpoint(what: String) -> void:
	# The last thing done is kept again and again.
	if not what.ends_with("-last"):
		if _has_noted.has(what):
			return
		_has_noted[what] = true
		_log.say("CHECKPOINT %s" % what, _me.player())
	var flow: FlowService = Services.other(&"flow") as FlowService
	if _options["checkpoints"] == "" or not flow.autosave.save_now():
		return
	DirAccess.make_dir_recursive_absolute(_options["checkpoints"])
	DirAccess.copy_absolute(
		FOLDER.path_join("%s.save" % SaveFiles.autosave_of(SLOT)),
		_options["checkpoints"].path_join("%s.save" % what)
	)


## A whole run is about twelve hours of play, so whatever grows shows here.
func _note_memory(_day: int) -> void:
	_log.say(
		(
			"MEMORY %.0f MB, %d objects, %d nodes, %d orphans"
			% [
				OS.get_static_memory_usage() / 1048576.0,
				Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
			]
		)
	)


func _report() -> void:
	Bot.let_go()
	(Services.other(&"flow") as FlowService).autosave.stop()
	print(_log.summary(_options["seed"].to_int()))
	if _options["out"] != "":
		var file: FileAccess = FileAccess.open(_options["out"], FileAccess.WRITE)
		file.store_string(_log.to_csv(_options["seed"].to_int()))
		file.close()
	var outcome: EscapeOutcome = EscapeOutcome.last
	if _options["soak"] != "":
		get_tree().quit(0 if _log.problem == "" else 1)
		return
	if _log.problem == "" and (outcome == null or String(outcome.ending_id) != _options["route"]):
		_log.fail("the ending is %s" % (outcome.ending_id if outcome != null else &"missing"))
	print("PASSED" if _log.problem == "" else "FAILED: %s" % _log.problem)
	get_tree().quit(0 if _log.problem == "" else 1)
