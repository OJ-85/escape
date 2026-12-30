extends GutTest
## What is on offer on which day.

const FACTIONS: Array[String] = ["holdouts", "terminal", "ferrymen", "choir", "fca"]


func test_every_job_comes_up_and_every_day_has_three() -> void:
	RegionService.current().reset()
	for faction: String in FACTIONS:
		var seen: Dictionary[StringName, bool] = {}
		for day: int in range(1, 200):
			var offers: Array[StringName] = JobBoard.offers(faction, day)
			assert_eq(offers.size(), JobBoard.JOBS_A_DAY, "%s on day %d" % [faction, day])
			assert_eq(offers, JobBoard.offers(faction, day), "the same when asked again")
			for quest: StringName in offers:
				seen[quest] = true
		for each: ContentDef in Content.registry(JobBoard.KIND).all():
			if String(each.id).get_slice(".", 1) == faction:
				for quest: StringName in (each as JobDef).quests_here():
					assert_true(seen.has(quest), "%s is offered some day" % quest)


func test_every_job_is_a_quest_that_can_be_taken_again() -> void:
	for each: ContentDef in Content.registry(JobBoard.KIND).all():
		for quest: StringName in (each as JobDef).quests():
			assert_true(Content.quests.has(quest), quest)
			var def: QuestDef = Content.quests.get_def(quest) as QuestDef
			assert_gt(def.repeat_after_hours, 0.0, quest)


func test_no_job_leads_to_a_place_that_this_run_lacks() -> void:
	var service: RegionService = RegionService.current()
	var seed_before: int = Rng.run_seed
	for run_seed: int in 12:
		Rng.run_seed = run_seed
		service.reset()
		for faction: String in FACTIONS:
			var seen: Dictionary[StringName, bool] = {}
			for day: int in range(1, 40):
				var offers: Array[StringName] = JobBoard.offers(faction, day)
				assert_eq(offers.size(), JobBoard.JOBS_A_DAY, "%s on day %d" % [faction, day])
				for quest: StringName in offers:
					seen[quest] = true
			for quest: StringName in seen:
				for objective: Dictionary in (Content.quests.get_def(quest) as QuestDef).objectives(
					&"work"
				):
					var place: StringName = StringName(objective.get("location", "") as String)
					assert_true(place == &"" or service.has_place(place), quest)
	Rng.run_seed = seed_before
	service.reset()


## Those who only live by day are few, and once they are dead the job could not be finished.
func test_whatever_is_hunted_comes_back_with_the_nights() -> void:
	var nightly: Dictionary[StringName, bool] = {}
	for each: ContentDef in Content.registry(&"night_spawns").all():
		nightly[(each as NightSpawnDef).enemy] = true
	for each: ContentDef in Content.registry(JobBoard.KIND).all():
		if (each as JobDef).kind == &"hunt":
			for target: Dictionary in (each as JobDef).targets:
				var enemy: StringName = StringName(target["enemy"] as String)
				assert_true(nightly.has(enemy), "%s hunts %s" % [each.id, enemy])


## Neither a pack nor a parcel for a stranger belongs into the player's home, and nobody sends the
## player to the place where they are standing.
func test_no_job_leads_to_a_hideout_or_to_the_giver() -> void:
	for each: ContentDef in Content.registry(JobBoard.KIND).all():
		var job: JobDef = each as JobDef
		for target: Dictionary in job.targets:
			if not target.has("location"):
				continue
			var parts: PackedStringArray = (target["location"] as String).split(".")
			var base: String = "res://content/locations/%s/%s" % [parts[1], parts[2]]
			var location: MapLocation = (
				(load(base + ".tscn") as PackedScene).instantiate() as MapLocation
			)
			assert_does_not_have(location.tags, "hideout", target["location"] as String)
			location.free()
			var map: String = FileAccess.get_file_as_string(base + ".map")
			assert_false(
				"npc=%s\n" % _giver_of(job) in map, "%s to %s" % [job.id, target["location"]]
			)


func _giver_of(job: JobDef) -> StringName:
	var faction: String = String(job.id).get_slice(".", 1)
	return (
		(Content.registry(JobBoard.KIND).get_def(StringName("job.%s.board" % faction)) as JobDef)
		. giver
	)


func test_the_grapple_line_of_the_scouting_job_is_paid_once() -> void:
	Services.save.reset()
	var player: Node2D = ComponentFixture.entity()
	player.add_to_group(Groups.PLAYER)
	var inventory: InventoryComponent = InventoryComponent.new()
	player.add_child(inventory)
	add_child_autofree(player)
	add_child_autofree(QuestLog.new())
	var template: JobDef = Content.registry(JobBoard.KIND).get_def(&"job.terminal.scout") as JobDef
	for quest: StringName in template.quests():
		StoryRules.apply_all((Content.quests.get_def(quest) as QuestDef).on_complete)
	assert_eq(inventory.count_of(&"item.grapple_line"), 1)
	assert_eq(inventory.count_of(&"item.hot_meal"), template.quests().size(), "the rest each time")
	Services.save.reset()
