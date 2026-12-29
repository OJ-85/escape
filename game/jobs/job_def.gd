class_name JobDef
extends ContentDef
## A template from which tools/jobs/expand.py makes repeatable quests, from content/jobs.
## See docs/features/jobs.md.

## Such as &"clear". The one called &"board" describes who gives the jobs.
var kind: StringName = &""
var giver: StringName = &""
var targets: Array[Dictionary] = []


## The quests made from this template, one for each target.
func quests() -> Array[StringName]:
	var name_of_job: String = String(id).trim_prefix("job.").replace(".", "_")
	var result: Array[StringName] = []
	for target: Dictionary in targets:
		result.append(StringName("quest.jobs.%s_%s" % [name_of_job, target["key"]]))
	return result
