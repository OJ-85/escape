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
