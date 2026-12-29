extends GutTest
## Which containers are locked, and what is in them.

const REGIONS: Array[String] = ["millrace", "brennock", "stacks", "coldwater", "buffer"]
const RUNS: int = 20
const ROLLS: int = 2000


func after_each() -> void:
	Rng.seed_run(1)


func _locations(region: String) -> Array[MapLocation]:
	var result: Array[MapLocation] = []
	for file: String in ResourceLoader.list_directory("res://content/locations/" + region):
		if file.ends_with(".tscn") and file != "first_playable.tscn":
			var scene: PackedScene = load("res://content/locations/%s/%s" % [region, file])
			result.append(autofree(scene.instantiate()) as MapLocation)
	return result


func _table_of(marker: MapMarker) -> LootTable:
	return Content.loot.get_def(StringName(marker.text("loot"))) as LootTable


func test_about_one_container_in_seven_is_locked_in_every_region() -> void:
	var all: int = 0
	var all_locked: int = 0
	for region: String in REGIONS:
		var count: int = 0
		var locked: int = 0
		for location: MapLocation in _locations(region):
			for marker: MapMarker in location.markers(&"container"):
				for run: int in RUNS:
					Rng.seed_run(run + 1)
					count += 1
					if LootContainer.is_meant_to_be_locked(marker, _table_of(marker)):
						locked += 1
						assert_false(location.tags.has("hideout"), marker.save_id)
		assert_between(float(locked) / count, 0.1, 0.18, region)
		all += count
		all_locked += locked
	assert_between(float(all_locked) / all, 0.12, 0.15, "in the whole state")


func test_nothing_the_story_needs_is_behind_a_lock() -> void:
	var table: LootTable = LootTable.new()
	assert_false(table.can_be_locked(), "an empty one")
	table.rolls = [{"item": "item.scrap", "chance": 0.5}] as Array[Dictionary]
	assert_true(table.can_be_locked())
	for entry: Dictionary in [
		{"item": "item.scrap"},
		{"item": "item.bloom", "chance": 0.5, "tier": "night"},
		{"item": "item.aviation_fuel", "chance": 0.5},
	]:
		table.rolls = [{"item": "item.tape", "chance": 0.5}, entry] as Array[Dictionary]
		assert_false(table.can_be_locked(), str(entry))


func test_a_lock_is_worth_a_lockpick() -> void:
	for table_id: StringName in [
		&"loot.common.garage", &"loot.common.office", &"loot.common.police"
	]:
		var table: LootTable = Content.loot.get_def(table_id) as LootTable
		var open: float = 0.0
		var locked: float = 0.0
		for index: int in ROLLS:
			var id: StringName = StringName("box_%d" % index)
			open += _worth(table.roll(id, 0.3))
			var behind: Array[ItemStack] = table.roll(id, 0.3, true)
			assert_false(behind.is_empty())
			locked += _worth(behind)
		gut.p("%s: %.1f open, %.1f locked" % [table_id, open / ROLLS, locked / ROLLS])
		assert_between(locked / open, 1.4, 3.0, table_id)


func _worth(stacks: Array[ItemStack]) -> float:
	var total: float = 0.0
	for stack: ItemStack in stacks:
		total += ItemDef.of(stack).value * stack.count
	return total


func test_old_saves_have_no_locked_containers() -> void:
	var container: LootContainer = LootContainer.create(&"loot.common.office", "safe", &"test.box")
	add_child_autofree(container)
	container.is_locked = true
	var state: Dictionary = container.save_state()
	container.unlock()
	container.load_state(state)
	assert_true(container.is_locked)
	state.erase("locked")
	container.load_state(state)
	assert_false(container.is_locked)
	assert_eq(container.interactable.prompt_key, LootContainer.SEARCH)
