extends GutTest
## Mistakes in scenario files are found and named before anything is played.

const ROOT: String = "res://tests/scenario"


func _mistakes(steps: Array) -> String:
	return "\n".join(BotScenario.new({"sandbox": "core/room", "steps": steps}).mistakes)


func test_a_correct_scenario_has_no_mistakes() -> void:
	var steps: Array = [
		{"do": "go_to", "at_m": [1, 2]},
		{"do": "press", "action": "interact"},
		{"do": "wait_until", "expect": "day() == 1", "within": 1},
	]
	assert_eq(_mistakes(steps), "")


func test_mistakes_name_the_step() -> void:
	assert_string_contains(_mistakes([{"do": "stop_aiming"}, {"do": "fly"}]), "step 2: 'do'")
	assert_string_contains(_mistakes([{"do": "go_to"}]), "step 1 (go_to): needs at_m or target")
	assert_string_contains(_mistakes([{"do": "wait", "secs": 1}]), "does not take 'secs'")
	assert_string_contains(_mistakes([{"do": "press", "action": "x"}]), "no such action: x")
	assert_string_contains(_mistakes([3]), "step 1: 'do'")


func test_mistakes_outside_the_steps() -> void:
	var scenario: BotScenario = BotScenario.new({"sandbx": "core"})
	assert_eq(scenario.mistakes.size(), 3, "unknown key, no sandbox, no steps")


func test_a_file_that_is_not_json_is_a_mistake() -> void:
	var scenario: BotScenario = BotScenario.from_file("res://tools/bot/run.sh")
	assert_string_contains(scenario.mistakes[0], "not a JSON object")


## A file without a script beside it would never be played, and nobody would notice.
func test_every_scenario_file_is_correct_and_is_played() -> void:
	for feature: String in DirAccess.get_directories_at(ROOT):
		var folder: String = ROOT.path_join(feature)
		var scenarios: int = 0
		var is_played: bool = false
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				scenarios += 1
				var scenario: BotScenario = BotScenario.from_file(folder.path_join(file))
				assert_eq("\n".join(scenario.mistakes), "", "%s/%s" % [feature, file])
			elif file.begins_with("test_") and file.get_extension() == "gd":
				var source: String = FileAccess.get_file_as_string(folder.path_join(file))
				is_played = is_played or source.contains("extends ScenarioFileTest")
		assert_true(scenarios == 0 or is_played, "%s needs a ScenarioFileTest" % feature)
