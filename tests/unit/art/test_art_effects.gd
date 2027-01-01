extends GutTest

var world: WorldRoot = null
var effects: ArtEffects = null


func before_each() -> void:
	world = WorldRoot.new()
	add_child_autofree(world)
	effects = world.find_children("*", "ArtEffects", true, false)[0] as ArtEffects


func after_each() -> void:
	Content.tuning(&"art").clear_overrides()


func _request(id: StringName) -> void:
	Events.fx.effect_requested.emit(
		id, Vector2(10, 0), Layers.Level.ROOF, {"direction": Vector2.RIGHT}
	)


func test_every_effect_uses_existing_art() -> void:
	for content: ContentDef in Content.registry(&"effects").all():
		var def: ArtEffectDef = content as ArtEffectDef
		for burst: Dictionary in def.bursts:
			assert_true(Assets.has(StringName(burst["sprite"] as String)))
		for sprite: String in def.decal.get("sprites", []):
			assert_true(Assets.has(StringName(sprite)), sprite)


func test_a_hit_leaves_blood_on_its_own_level() -> void:
	_request(&"fx.combat.hit")
	assert_eq(effects.decal_count(), 1)
	var roof: Node2D = world.level_container(Layers.Level.ROOF)
	assert_gt(roof.get_child_count(), 1)
	for child: Node in roof.get_children():
		assert_eq((child as CanvasItem).light_mask, Layers.light_bit(Layers.Level.ROOF))
	assert_eq(world.level_container(Layers.Level.STREET).get_child_count(), 0)


func test_unknown_effect_is_remembered_not_an_error() -> void:
	_request(&"fx.nobody.made_this")
	assert_has(effects.missing, &"fx.nobody.made_this")


func test_old_marks_make_room_for_new_ones() -> void:
	Content.tuning(&"art").override("effects.decal_limit", 5)
	for _index: int in 12:
		_request(&"fx.combat.hit")
	assert_eq(effects.decal_count(), 5)


func test_only_bodies_that_bleed_leave_a_pool() -> void:
	var body: Node2D = Node2D.new()
	add_child_autofree(body)
	Events.combat.entity_died.emit(body, DamageInfo.new())
	assert_eq(effects.decal_count(), 0)
	body.add_to_group(Groups.INFECTED)
	Events.combat.entity_died.emit(body, DamageInfo.new())
	assert_eq(effects.decal_count(), 1)
	effects.clear_decals()
	assert_eq(effects.decal_count(), 0)


func test_blood_arrives_on_the_fourth_step_along_the_strike() -> void:
	var p := Vector2(50, 100)
	var way := Vector2(0.6, -0.8)
	effects.show_effect(
		&"fx.combat.hit", p, Layers.Level.STREET, {"direction": way, "limb": CombatDamage.HEAD}
	)
	var decal: Sprite2D = effects._decals[0]
	var hit := world.level_container(Layers.Level.STREET).get_child(0) as ImpactFrames
	assert_eq(hit.kind, &"bone")
	assert_almost_eq(hit.rotation, way.angle(), 0.001)
	assert_false(decal.visible)
	assert_almost_eq(decal.position, p + way * hit._landing, Vector2.ONE * 0.001)
	await wait_seconds(ImpactFrames.LAND + 0.07)
	assert_true(decal.visible)


func test_hard_targets_and_shoves_leave_no_blood() -> void:
	var window := MapWindow.new()
	var door := MapDoor.new()
	autofree(door)
	autofree(window)
	for item: Node in [window, door]:
		effects.show_effect(&"fx.combat.hit", Vector2.ZERO, Layers.Level.ROOF, {"target": item})
	for data: Dictionary in [{"steel": true}, {"harmless": true}]:
		effects.show_effect(&"fx.combat.hit", Vector2.ZERO, Layers.Level.ROOF, data)
	assert_eq(effects.decal_count(), 0)
	var kinds: Array[StringName] = []
	for child: Node in world.level_container(Layers.Level.ROOF).get_children():
		kinds.append((child as ImpactFrames).kind)
	assert_eq(kinds, [&"glass", &"wood", &"metal"])


func test_ground_material_comes_from_the_tile_including_alternates() -> void:
	for example: String in ["water", "dirt_b", "wall_metal", "floor_wood", "wall_brick"]:
		var types: Dictionary = {
			"water": &"water",
			"dirt_b": &"earth",
			"wall_metal": &"metal",
			"floor_wood": &"wood",
			"wall_brick": &"stone"
		}
		assert_eq(ImpactCast.terrain("tile.world." + example), types[example])


func test_parry_keeps_its_own_shape_when_flashes_are_off() -> void:
	var old := AccessFlash.amount()
	Settings.set_value(AccessFlash.SETTING, 0.0)
	_request(&"fx.combat.parry")
	effects.show_effect(&"fx.combat.block", Vector2.ZERO, Layers.Level.ROOF, {"parried": true})
	Settings.set_value(AccessFlash.SETTING, old)
	var shapes: Array[StringName] = []
	for child: Node in world.level_container(Layers.Level.ROOF).get_children():
		if child is ImpactFrames:
			shapes.append((child as ImpactFrames).kind)
		if child is PointLight2D:
			assert_eq((child as PointLight2D).energy, 0.0)
		if child is CPUParticles2D:
			assert_eq((child as CPUParticles2D).modulate.a, 0.0)
	assert_eq(shapes, [&"parry"])


func test_unknown_bearing_gives_the_bead_and_mark_the_same_heading() -> void:
	effects.show_effect(&"fx.combat.hit", Vector2.ZERO, Layers.Level.STREET)
	var hit := world.level_container(Layers.Level.STREET).get_child(0) as ImpactFrames
	var decal: Sprite2D = effects._decals[0]
	assert_almost_eq(hit.rotation, decal.position.angle(), 0.001)
