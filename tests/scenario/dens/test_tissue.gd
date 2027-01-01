extends DenTest


func test_a_step_shakes_threads_on_the_same_floor_and_a_beam_retracts_them() -> void:
	await open_den(&"den.millrace.clinic")
	var fringe: DenTissue
	var threads: DenTissue
	for node: Node in sandbox.world.find_children("*", "DenTissue", true, false):
		if (node as DenTissue).kind == DenTissue.Kind.THREAD:
			threads = node as DenTissue
		if (node as DenTissue).kind == DenTissue.Kind.WALL:
			fringe = node as DenTissue
	assert_not_null(fringe)
	assert_not_null(threads)
	if threads == null:
		return
	await bot.seconds(2.)
	var noise := NoiseEvent.new()
	noise.id = &"noise.walk"
	noise.position = threads._picture.global_position
	noise.level = Layers.Level.STREET
	Events.senses.noise_emitted.emit(noise)
	assert_eq(threads.tremor, 0.)
	noise.level = Layers.Level.BELOW
	Events.senses.noise_emitted.emit(noise)
	assert_eq(threads.tremor, 1.)
	var before := threads.spread
	var lamp := WorldLight.new()
	lamp.radius_m = 4.
	threads._picture.add_child(lamp)
	lamp.range_item_cull_mask = Layers.light_bit(Layers.Level.BELOW)
	await bot.seconds(.9)
	assert_eq(threads.tremor, 0.)
	assert_lt(threads.spread, before - .4)
	lamp.free()
	await bot.seconds(2.)
	assert_gt(threads.spread, .9)


func test_a_shot_can_draw_blood_but_only_cutting_breaks_the_den() -> void:
	await open_den(&"den.millrace.clinic")
	var organ := heart()
	var at := organ.global_position
	var side := Vector2(70., 0.)
	WeaponTracer.trace(organ, at - side, at + side, Layers.Level.STREET)
	WeaponTracer.trace(organ, at - side, at - side * .5, Layers.Level.BELOW)
	assert_eq(organ._look.recoil, Vector2.ZERO)
	WeaponTracer.trace(organ, at - side, at + side, Layers.Level.BELOW)
	assert_gt(organ._look.recoil.x, 0.)
	assert_false(den().state_of(den().def.id).is_broken)
	var before := organ._sprite
	organ.cut(player())
	assert_true(den().state_of(den().def.id).is_broken)
	await bot.seconds(.8)
	assert_false(is_instance_valid(before))
	assert_same(organ._sprite.texture, Assets.texture(&"sprite.dens.heart_cut"))


func test_melee_blood_needs_an_active_swing_facing_the_heart() -> void:
	await open_den(&"den.millrace.clinic")
	var organ := heart()
	var at := organ.global_position
	player().global_position = at - Vector2(34., 0.)
	bot.aim_at(at - Vector2(120., 0.))
	await bot.seconds(.3)
	await bot.press(&"attack_light")
	for i: int in 50:
		await bot.frames(1)
		assert_eq(organ._look.recoil, Vector2.ZERO)
	player().global_position = at - Vector2(34., 0.)
	bot.aim_at(at + Vector2(100., 0.))
	await bot.seconds(.3)
	await bot.press(&"attack_light")
	var moved := false
	for i: int in 38:
		await bot.frames(1)
		moved = moved or organ._look.recoil.x > 0.
	bot.stop_aiming()
	assert_true(moved)
	assert_false(organ.is_cut)
