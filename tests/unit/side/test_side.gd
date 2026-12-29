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


## Landmarks are in every run. Other places are drawn, and a story must not depend on luck.
func test_every_spot_is_in_a_place_that_every_run_has() -> void:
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
		assert_true(always.has(spot.location), "%s in %s" % [spot.id, spot.location])
		assert_ne(spot.person == &"", spot.dialogue == &"", "%s is one of the two" % spot.id)
