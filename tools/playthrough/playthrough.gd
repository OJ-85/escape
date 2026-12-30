extends Node
## Command line front of the playthrough. Use it through tools/playthrough/run.sh.

const FOLDER: String = "user://playthrough"
const SLOT: StringName = &"slot_1"
const DEFAULTS: Dictionary[String, String] = {
	"seed": "1",
	"skill": "0.6",
	"out": "",
	"until": "6",
	"unhurt": "no",
	"mode": "standard",
	"settings": ""
}


func _ready() -> void:
	var options: Dictionary[String, String] = DEFAULTS.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not DEFAULTS.has(parts[0]):
			printerr("Unknown option %s. Known: %s" % [argument, ", ".join(DEFAULTS.keys())])
			get_tree().quit(2)
			return
		options[parts[0]] = parts[1]
	(Services.save as SaveFiles).folder = FOLDER
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	# Nobody looks, so the rays that only draw the edge of the view are a waste of time.
	Content.tuning(&"senses").override("sight.cone_rays", 2)
	Content.tuning(&"senses").override("sight.near_rays", 1)
	# The flow frees the current scene, which must not be this one.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	var log_book: PlaythroughLog = PlaythroughLog.new()
	var flow: FlowService = Services.other(&"flow") as FlowService
	RunMode.current().next_id = StringName(options["mode"])
	if not _change_settings(options["settings"]):
		get_tree().quit(2)
		return
	await flow.new_game(SLOT, options["seed"].to_int())
	var survivor: PlaythroughBot = PlaythroughBot.new(
		get_tree(), log_book, options["skill"].to_float()
	)
	HealthComponent.of(survivor.player()).invulnerable = options["unhurt"] == "yes"
	var story: PlaythroughAct1 = _create_story(survivor, log_book)
	story.last_day = options["until"].to_int()
	await story.play()
	Bot.let_go()
	flow.autosave.stop()
	print(log_book.summary(options["seed"].to_int()))
	if options["out"] != "":
		var file: FileAccess = FileAccess.open(options["out"], FileAccess.WRITE)
		file.store_string(log_book.to_csv(options["seed"].to_int()))
		file.close()
	print("PASSED" if log_book.problem == "" else "FAILED: %s" % log_book.problem)
	get_tree().quit(0 if log_book.problem == "" else 1)


## Takes "setting.a=true,setting.b=0.5". False when one of them does not exist.
func _change_settings(list: String) -> bool:
	for pair: String in list.split(",", false):
		var id: StringName = StringName(pair.get_slice("=", 0))
		var written: String = pair.get_slice("=", 1)
		var usual: Variant = Settings.value(id)
		if usual == null:
			printerr("Unknown setting %s" % id)
			return false
		# Choices are words even when they look like numbers.
		Settings.set_value(id, written if usual is String else str_to_var(written))
		print("%s is %s" % [id, Settings.value(id)])
	return true


## The demo plays another one.
func _create_story(survivor: PlaythroughBot, log_book: PlaythroughLog) -> PlaythroughAct1:
	return PlaythroughAct1.new(survivor, log_book)
