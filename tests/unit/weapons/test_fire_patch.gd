extends GutTest

const STREET := Layers.Level.STREET
var world: WorldRoot


func before_each() -> void:
	world = WorldRoot.new()
	add_child_autofree(world)


func _zone(id: StringName) -> WeaponZone:
	var data := ThrowableDef.by_id(id).zone
	var fire := WeaponZone.new(data, null, &"")
	world.spawn(fire, Vector2.ZERO, STREET)
	return fire


func _patch(source: Node) -> HazardPatch:
	return source.find_children("*", "HazardPatch", false, false)[0] as HazardPatch


func test_petrol_and_both_flares_match_the_damage_reach_and_keep_the_light() -> void:
	var names: Array[StringName] = [
		&"throwable.petrol_bomb", &"throwable.flare", &"throwable.uv_flare"
	]
	for i: int in names.size():
		var zone := _zone(names[i])
		var patch := _patch(zone)
		var data := ThrowableDef.by_id(names[i]).zone
		assert_eq(patch.kind as int, i)
		assert_eq(patch.reach, Units.m(data["radius_m"] as float))
		assert_almost_eq(patch.rim[0].length(), patch.reach, .01)
		assert_eq(zone._light.radius_m, (data["light"] as Dictionary)["radius_m"] as float)
		assert_true(zone._light.enabled)
		assert_eq(zone._light.uv, 1.0 if i == 2 else 0.0)


func test_door_clips_fire_only_on_its_own_level_and_moving_it_reveals_ground() -> void:
	var wall := preload("res://game/core/sandbox/wall.tscn").instantiate() as SandboxWall
	wall.size = Vector2(12, 48)
	world.spawn(wall, Vector2(31, 0), STREET)
	await wait_physics_frames(2)
	var fire := _patch(_zone(&"throwable.petrol_bomb"))
	assert_almost_eq(fire.rim[0].x, 25., 0.01)
	assert_almost_eq(fire.rim[HazardPatch.SPOKES >> 2].y, fire.reach, 0.01)
	var roof := AcidPool.spill(get_tree(), Vector2.ZERO, Layers.Level.ROOF)
	var above := _patch(roof)
	assert_almost_eq(above.rim[0].x, Units.m(roof.radius_m), .01)
	wall.position = Vector2(200, 0)
	await wait_physics_frames(10)
	assert_almost_eq(fire.rim[0].x, fire.reach, 0.01)


func test_blast_uses_the_bombs_radius_and_lasts_less_than_a_second() -> void:
	var box := world.level_container(STREET)
	var data := ThrowableDef.by_id(&"throwable.pipe_bomb").blast
	var metres := data["radius_m"] as float
	WeaponBlast.hurt(box, Vector2(10, 20), STREET, metres, data, 0.3, null)
	var patch := _patch(box)
	assert_eq(patch.kind, HazardPatch.Kind.BLAST)
	assert_eq(patch.position, Vector2(10, 20))
	assert_eq(patch.reach, Units.m(metres))
	await wait_physics_frames(58)
	assert_false(is_instance_valid(patch))


func test_fire_damage_ticks_do_not_create_more_blasts() -> void:
	var fire := _zone(&"throwable.petrol_bomb")
	await wait_physics_frames(40)
	assert_eq(world.find_children("*", "HazardPatch", true, false).size(), 1)
	assert_eq(_patch(fire).kind, HazardPatch.Kind.PETROL)
