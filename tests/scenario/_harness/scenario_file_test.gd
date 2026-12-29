class_name ScenarioFileTest
extends ScenarioTest
## Plays every scenario file beside the script that extends this one. The script needs only
## one line: `extends ScenarioFileTest`.


func test_scenario_file(file: String = use_parameters(_files())) -> void:
	var scenario: BotScenario = BotScenario.from_file(_folder().path_join(file))
	var problem: String = await scenario.play(self)
	if scenario.sandbox != null:
		autofree(scenario.sandbox)
	if problem != "":
		gut.p("\n".join(scenario.report))
	assert_eq(problem, "", file)


func _folder() -> String:
	return (get_script() as Script).resource_path.get_base_dir()


func _files() -> Array[String]:
	var result: Array[String] = []
	for file: String in DirAccess.get_files_at(_folder()):
		if file.get_extension() == "json":
			result.append(file)
	return result
