extends GutTest


func before_each() -> void:
	Services.save.reset()


func _box(kind: String) -> LootContainer:
	var box := LootContainer.create(&"loot.common.office", kind, StringName("test." + kind))
	add_child_autofree(box)
	return box


func test_locks_and_search_states_survive_saves() -> void:
	var box := _box("safe")
	var state := box.save_state()
	state["locked"] = true
	box.load_state(state)
	assert_eq(box.visual.get_child_count(), 2)
	assert_eq(
		(box.visual.get_child(1) as Sprite2D).texture, Assets.texture(&"sprite.world.padlock")
	)
	box.unlock()
	assert_eq(box.visual.get_child_count(), 1)
	state["locked"] = false
	state["opened"] = true
	box.load_state(state)
	assert_eq(box.visual.get_child_count(), 3)
	assert_lt((box.visual.get_child(-1) as Sprite2D).scale.x, 0.0)


func test_goods_follow_the_grid_without_reopening_the_lid() -> void:
	for kind: String in ["crate", "locker", "shelf", "fridge", "trash", "safe"]:
		var box := _box(kind)
		var grid: ItemGrid = ItemStorage.of(box).grid
		grid.clear()
		grid.add(ItemStack.create(&"item.wood", 1))
		box.interactable.interact(self)
		var goods: Sprite2D = box._look._goods
		assert_true(goods.visible, kind)
		grid.clear()
		assert_false(goods.visible, kind)
		assert_eq(box.interactable.prompt_key, LootContainer.EMPTY)
		grid.add(ItemStack.create(&"item.wood", 1))
		assert_true(goods.visible, kind)
		assert_same(box._look._goods, goods)
		box._look.pose(box, false, true, true, true)
		assert_eq(box.visual.get_child_count(), 1, "a fresh night search hides contents")


func test_the_hatch_turns_about_one_edge_and_a_ladder_settles() -> void:
	for key: String in ["hatch", "ladder"]:
		var scene: PackedScene = load("res://game/world/things/map_link.tscn")
		var link := scene.instantiate() as MapLink
		var marker := MapMarker.new()
		marker.props = {"kind": key, "to": "roof"}
		link.map_setup(marker)
		add_child_autofree(link)
		link.start_climb()
		link.climb(.37)
		if key == "hatch":
			var lid := link.visual.get_child(1) as Sprite2D
			assert_lt(lid.scale.x, 0.)
			assert_almost_eq(lid.position.x, -12., .01)
			link.release_climb()
			link._close.pause()
			link._close.custom_step(.27)
			assert_almost_eq(lid.scale.x, Units.ART_SCALE, .001)
		else:
			assert_gt(absf(link.visual.rotation), .01)
			link.release_climb()
			assert_almost_eq(link.visual.rotation, 0., .001)
			assert_eq(link.visual.position, Vector2.ZERO)
