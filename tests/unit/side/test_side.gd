extends GutTest
## The side stories as data: how many there are, and that each can be found.

const PREFIX: String = "quest.side."


func _stories() -> Array[ContentDef]:
	return Content.quests.all().filter(
		func(def: ContentDef) -> bool: return String(def.id).begins_with(PREFIX)
	)


func test_there_are_fifteen_and_each_has_a_choice_of_ends_or_steps() -> void:
	assert_gte(_stories().size(), 15)
	for story: ContentDef in _stories():
		assert_gte((story as QuestDef).stages.size(), 1, story.id)


## Landmarks are in every run. A story that needs another place must only be offered in runs that
## have it, or somebody would look for it in vain.
func test_every_spot_is_in_a_place_that_stands_when_its_story_is_offered() -> void:
	var always: Dictionary[StringName, bool] = {}
	for each: ContentDef in Content.registry(&"regions").all():
		for run_seed: int in 12:
			var plan: RegionPlan = RegionGenerator.generate(each as RegionDef, run_seed)
			for place: RegionPlace in plan.places:
				if run_seed == 0:
					always[place.location_id] = true
			for id: StringName in always.keys():
				if (each as RegionDef).id.get_slice(".", 1) == String(id).get_slice(".", 1):
					if plan.place(id) == null:
						always.erase(id)
	for each: ContentDef in Content.registry(SideSystem.KIND).all():
		var spot: SideSpotDef = each as SideSpotDef
		assert_true(
			always.has(spot.location) or _asks_for(spot), "%s in %s" % [spot.id, spot.location]
		)
		assert_ne(spot.person == &"", spot.dialogue == &"", "%s is one of the two" % spot.id)


## Whether every story that uses a spot asks for its place. A person may stand there anyway.
func _asks_for(spot: SideSpotDef) -> bool:
	var stories: Array[StringName] = []
	for condition: Dictionary in spot.when:
		if condition.has("quest"):
			stories.append(StringName(condition["quest"] as String))
	if spot.person != &"":
		for story: ContentDef in _stories():
			if '"at":"%s"' % spot.location in JSON.stringify((story as QuestDef).stages):
				stories.append(story.id)
	for id: StringName in stories:
		var wanted: Dictionary = {"if": "place_stands", "location": String(spot.location)}
		if not (Content.quests.get_def(id) as QuestDef).requires.has(wanted):
			return false
	return not stories.is_empty()


## Hideouts are the player's homes, and nobody else may be living there. The first depot is where
## the player wakes up.
func test_nobody_lives_or_speaks_in_a_home_of_the_player() -> void:
	for each: ContentDef in Content.registry(SideSystem.KIND).all():
		var spot: SideSpotDef = each as SideSpotDef
		if spot.person == &"" and not _has_a_voice(spot.dialogue):
			continue
		assert_ne(spot.location, &"location.millrace.line_depot", spot.id)
		var parts: PackedStringArray = String(spot.location).split(".")
		var map: String = "res://content/locations/%s/%s.tscn" % [parts[1], parts[2]]
		var location: MapLocation = (load(map) as PackedScene).instantiate() as MapLocation
		assert_does_not_have(location.tags, "hideout", "%s in %s" % [spot.id, spot.location])
		location.free()


func _has_a_voice(dialogue: StringName) -> bool:
	for node: Dictionary in DialogueDef.find(dialogue).nodes:
		for line: Dictionary in node.get("lines", []):
			if line.has("speaker"):
				return true
	return false
