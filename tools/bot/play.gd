extends Node
## Command line front of the bot. Use it through tools/bot/run.sh.
##   --scenario=<file>                play a scenario file
##   --probe=<sandbox> --frames=<n>   measure a sandbox, and say so when --median-ms is exceeded


func _ready() -> void:
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	var scenario: BotScenario = null
	if options.has("scenario"):
		scenario = BotScenario.from_file(options["scenario"])
	else:
		scenario = BotScenario.new(_probe_scenario(options))
	var problem: String = await scenario.play(self)
	print("\n".join(scenario.report))
	print("PASSED" if problem == "" else "FAILED: %s" % problem)
	get_tree().quit(0 if problem == "" else 1)


func _probe_scenario(options: Dictionary[String, String]) -> Dictionary:
	var step: Dictionary = {"do": "measure", "frames": options.get("frames", "300").to_float()}
	if options.has("median-ms"):
		step["median_ms"] = options["median-ms"].to_float()
	# The first second is spent on loading and compiling shaders.
	var warm_up: Dictionary = {"do": "wait", "seconds": 1.0}
	return {"sandbox": options.get("probe", "core/room"), "steps": [warm_up, step]}
