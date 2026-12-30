class_name JobBoard
extends RefCounted
## Which jobs somebody has to give today. The same day of the same run always has the same ones.

const KIND: StringName = &"jobs"
const JOBS_A_DAY: int = 3


## The faction word a job quest belongs to, such as &"choir".
static func faction_of(quest: StringName) -> String:
	return String(quest).get_slice(".", 2).get_slice("_", 0)


## No two of them are of the same sort.
static func offers(faction: String, day: int) -> Array[StringName]:
	var templates: Array[JobDef] = []
	for each: ContentDef in Content.registry(KIND).all():
		var def: JobDef = each as JobDef
		if String(def.id).get_slice(".", 1) == faction and not def.targets.is_empty():
			templates.append(def)
	templates.sort_custom(func(a: JobDef, b: JobDef) -> bool: return String(a.id) < String(b.id))
	var random: RandomNumberGenerator = Rng.fixed(&"jobs", StringName("%s_%d" % [faction, day]))
	var result: Array[StringName] = []
	while result.size() < JOBS_A_DAY and not templates.is_empty():
		var def: JobDef = templates.pop_at(random.randi_range(0, templates.size() - 1))
		var quests: Array[StringName] = def.quests_here()
		if not quests.is_empty():
			result.append(quests[random.randi_range(0, quests.size() - 1)])
	return result
