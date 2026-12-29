extends GutTest
## Loot tables and the containers they fill.


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(3)


func _table(rolls: Array[Dictionary]) -> LootTable:
	var table: LootTable = LootTable.new()
	table.rolls = rolls
	return table


func _text(stacks: Array[ItemStack]) -> String:
	return ", ".join(
		stacks.map(func(each: ItemStack) -> String: return "%s %d" % [each.item_id, each.count])
	)


func _container() -> LootContainer:
	var scene: PackedScene = load("res://game/loot/loot_container.tscn")
	var container: LootContainer = scene.instantiate() as LootContainer
	var marker: MapMarker = MapMarker.new()
	marker.save_id = &"test.crate"
	marker.props = {"kind": "crate", "loot": "loot.test"}
	container.map_setup(marker)
	(container.get_node("Saveable") as Saveable).save_id = marker.save_id
	return container


func test_every_table_names_real_items() -> void:
	for def: ContentDef in Content.loot.all():
		for entry: Dictionary in (def as LootTable).rolls:
			assert_true(Content.items.has(StringName(entry["item"] as String)), str(entry))
	pass_test("checked")


func test_certain_and_impossible_rolls() -> void:
	var rolls: Array[Dictionary] = [
		{"item": "item.scrap", "min": 2.0, "max": 4.0}, {"item": "item.tape", "chance": 0.0}
	]
	for index: int in 20:
		var found: Array[ItemStack] = _table(rolls).roll(StringName("crate_%d" % index))
		assert_eq(found.size(), 1)
		assert_between(found[0].count, 2, 4)


func test_loot_follows_from_the_seed_and_the_container() -> void:
	var rolls: Array[Dictionary] = [{"item": "item.scrap", "min": 1.0, "max": 20.0}]
	var first: String = _text(_table(rolls).roll(&"a"))
	Rng.stream(&"loot").randi()
	assert_eq(_text(_table(rolls).roll(&"a")), first)
	var counts: Dictionary[String, bool] = {}
	for index: int in 10:
		counts[_text(_table(rolls).roll(StringName("crate_%d" % index)))] = true
	assert_gt(counts.size(), 1, "containers differ")


func test_a_container_is_filled_once_and_remembers_what_was_taken() -> void:
	var table: LootTable = _table([{"item": "item.scrap", "min": 5.0}] as Array[Dictionary])
	table.id = &"loot.test"
	Content.loot.add(table)
	var container: LootContainer = _container()
	add_child(container)
	watch_signals(Events.items)
	container.interactable.interact(self)
	assert_signal_emit_count(Events.items, "container_opened", 1)
	assert_true(container.is_opened)
	assert_eq(ItemStorage.of(container).grid.count_of(&"item.scrap"), 5)
	ItemStorage.of(container).grid.remove(&"item.scrap", 4)
	container.free()
	container = _container()
	add_child_autofree(container)
	assert_eq(ItemStorage.of(container).grid.count_of(&"item.scrap"), 1)
