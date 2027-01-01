extends GutTest

const VIEW := Rect2(0, 0, 512, 512)

var life: StreetLife


func before_each() -> void:
	life = StreetLife.new()
	add_child_autofree(life)
	life.set_process(false)


func _chunk(props: PackedStringArray) -> MapChunk:
	var loc := MapLocation.new()
	loc.location_id = &"location.millrace.test"
	loc.size_cells = Vector2i(MapPart.CELLS, MapPart.CELLS)
	add_child_autofree(loc)
	var part := MapPart.new()
	for i: int in props.size():
		part.prop_cells.append(Vector2i(i % 16, floori(i / 16.0)))
		part.prop_assets.append("sprite.world." + props[i])
	var chunk := MapChunk.new(loc, part)
	add_child_autofree(chunk)
	while not chunk.is_built:
		chunk.build_step()
	(Events.domain(&"world_map") as WorldMapEvents).chunk_loaded.emit(chunk)
	return chunk


func _choices(chunk: MapChunk) -> Array[Texture2D]:
	var samples: Array[Texture2D] = []
	for child: Node in chunk.get_children():
		if child is Sprite2D:
			samples.append((child as Sprite2D).texture)
	return samples


func test_marks_are_repeatable_without_advancing_the_run() -> void:
	var start := Rng.save_state()
	for kind: String in StreetLife.ALTERNATES:
		var props := PackedStringArray()
		for i: int in 64:
			props.append(kind)
		var marks := _choices(_chunk(props))
		assert_eq(marks, _choices(_chunk(props)), kind)
		for index: int in 4:
			var suffix := "" if index == 0 else "_%d" % (index + 1)
			assert_has(marks, Assets.texture(StringName("sprite.world." + kind + suffix)), kind)
	assert_eq(Rng.save_state(), start)


func test_no_motion_outside_the_view_or_in_memory() -> void:
	var chunk := _chunk(["tree_pine"])
	var plant: WindProp = life._neighbourhood[chunk][0]
	life.advance(0.1, Rect2(2000, 0, 512, 512), 1.0, null)
	assert_null(plant._material)
	life.advance(0.1, VIEW, 1.0, SightField.new())
	assert_null(plant._material)
	life.advance(0.1, VIEW, 1.0, null)
	var bend: Vector2 = plant._material.get_shader_parameter(&"bend")
	assert_gt(bend.length(), 0.0)
	chunk.hide()
	life.advance(1.0, VIEW, 0.0, null)
	assert_eq(plant._material.get_shader_parameter(&"bend"), bend)
	(Events.domain(&"world_map") as WorldMapEvents).chunk_unloading.emit(chunk)
	assert_false(life._neighbourhood.has(chunk))


func test_brush_does_not_give_away_an_unseen_actor() -> void:
	var chunk := _chunk(["bush", "hedge"])
	var actor := Node2D.new()
	actor.add_to_group(Groups.INFECTED)
	actor.position = Vector2(16, 16)
	add_child_autofree(actor)
	actor.modulate.a = 0.0
	life.advance(0.15, VIEW, 1.0, null)
	for plant: WindProp in life._neighbourhood[chunk]:
		assert_eq(plant._push, 0.0)
	actor.modulate.a = 1.0
	life.advance(0.15, VIEW, 1.0, null)
	for plant: WindProp in life._neighbourhood[chunk]:
		assert_eq(plant._push, 1.0)
	actor.position = Vector2(300, 300)
	life.advance(0.15, VIEW, 1.0, null)
	for plant: WindProp in life._neighbourhood[chunk]:
		assert_between(plant._push, 0.1, 0.9)
	life.advance(0.4, VIEW, 1.0, null)
	for plant: WindProp in life._neighbourhood[chunk]:
		assert_eq(plant._push, 0.0)


func test_litter_stays_near_its_cell_and_gusts_are_stronger_in_rain() -> void:
	var chunk := _chunk(["leaves", "tree_leafy", "papers"])
	var tree: WindProp = life._neighbourhood[chunk][1]
	var calm := 0.0
	for tick: int in 600:
		life.advance(1.0 / 60, VIEW, 0.0, null)
		var lean: Vector2 = tree._material.get_shader_parameter(&"bend")
		calm = maxf(calm, lean.length())
	var storm := 0.0
	var lifted: Dictionary = {}
	for tick: int in 600:
		life.advance(1.0 / 60, VIEW, 1.0, null)
		var lean: Vector2 = tree._material.get_shader_parameter(&"bend")
		storm = maxf(storm, lean.length())
		for plant: WindProp in life._neighbourhood[chunk]:
			var distance := plant.sprite.global_position.distance_to(plant.centre)
			if distance > Units.m(.1):
				lifted[plant] = true
			if distance > Units.m(.4):
				fail_test("Drifting outside the cell")
	assert_eq(lifted.size(), 2)
	assert_gt(calm, 0.0)
	assert_gt(storm, calm * 2.0)
