extends Node
## Command line front of the simulation. Use it through tools/sim/run.sh.

const DEFAULTS: Dictionary[String, String] = {
	"days": "100",
	"seed": "1",
	"skill": "0.5",
	"sandbox": "infected/yard",
	"models": "",
	"out": "",
}


func _ready() -> void:
	var options: Dictionary[String, String] = DEFAULTS.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not DEFAULTS.has(parts[0]):
			_stop("Unknown option %s. Known: %s" % [argument, ", ".join(DEFAULTS.keys())])
			return
		options[parts[0]] = parts[1]
	var models: PackedStringArray = options["models"].split(",", false)
	for model: String in models:
		if not Simulation.all_models().has(model):
			_stop("No model %s. Known: %s" % [model, ", ".join(Simulation.all_models().keys())])
			return
	if SandboxIndex.find(options["sandbox"]) == "":
		_stop("No such sandbox: %s" % options["sandbox"])
		return
	var simulation: Simulation = Simulation.new()
	simulation.run_seed = options["seed"].to_int()
	simulation.skill = options["skill"].to_float()
	await simulation.run(self, options["sandbox"], options["days"].to_int(), models)
	var file: FileAccess = FileAccess.open(options["out"], FileAccess.WRITE)
	if file == null:
		_stop("Cannot write to '%s'" % options["out"])
		return
	file.store_string(SimTable.to_csv(simulation.rows))
	file.close()
	print(SimTable.summary(simulation.rows))
	print("%d days in %s" % [simulation.rows.size(), options["out"]])
	get_tree().quit()


func _stop(message: String) -> void:
	printerr(message)
	get_tree().quit(2)
