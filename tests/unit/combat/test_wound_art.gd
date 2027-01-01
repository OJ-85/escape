extends GutTest


func _rig(id: StringName = &"rig.human") -> ArtRig:
	var actor := CombatFixture.fighter(&"infected")
	var rig := ArtRig.new()
	rig.rig_id = id
	actor.add_child(rig)
	add_child_autofree(actor)
	return rig


func test_broken_arm_droops_and_can_be_restored() -> void:
	var rig := _rig()
	var info := CombatFixture.hit(38., DamageInfo.SLASH)
	info.limb = CombatDamage.ARMS
	info.position = Vector2(1., -5.)
	var body := CombatBody.of(rig)
	HealthComponent.of(rig).apply_damage(info)
	rig.advance(.2)
	assert_lt(rig.socket(&"hand_l").position.x, 0.)
	assert_true(body._wounds._marks.has(&"hand_l"))
	var saved := body.save_state()
	body.restore()
	assert_false(rig.injury.is_valid())
	body.load_state(saved)
	rig.advance(.2)
	assert_lt(rig.socket(&"hand_l").position.x, 0.)
	body.restore()
	rig.advance(.2)
	assert_gt(rig.socket(&"hand_l").position.x, 0.)


func test_a_broken_leg_stops_stepping_on_a_rig_without_a_crawl() -> void:
	var rig := _rig()
	var info := CombatFixture.hit(44.)
	info.limb = CombatDamage.LEGS
	HealthComponent.of(rig).apply_damage(info)
	rig.velocity = Vector2.RIGHT * Units.m(.8)
	for i: int in 10:
		rig.advance(.1)
		assert_lt(rig.socket(&"leg_r").position.x, Units.m(-.2))


func test_marks_follow_head_even_when_switching_to_a_sheet() -> void:
	var rig := _rig(&"rig.husk")
	var health := HealthComponent.of(rig)
	var info := CombatFixture.hit(4.)
	info.limb = CombatDamage.HEAD
	health.apply_damage(info)
	var marks := CombatBody.of(rig)._wounds
	health.apply_damage(info)
	assert_eq(marks._marks.size(), 1)
	for clip: StringName in [&"dead_blast", &"dead_back"]:
		rig.play(clip)
		rig.advance(.52)
		marks.place_marks()
		assert_eq(marks._marks[&"head"].global_position, rig.socket(&"head").global_position)


func test_blocked_hits_and_fire_do_not_splatter() -> void:
	var rig := _rig()
	var info := CombatFixture.hit(3.)
	info.meta[CombatDamage.META_BLOCKED] = true
	HealthComponent.of(rig).apply_damage(info)
	HealthComponent.of(rig).apply_damage(CombatFixture.hit(3., DamageInfo.FIRE))
	assert_true(CombatBody.of(rig)._wounds._marks.is_empty())


func test_direction_gun_and_heavy_blow_change_the_fall() -> void:
	var info := CombatFixture.hit(80., DamageInfo.PIERCE)
	info.direction = Vector2.LEFT
	var front := CombatFall.start(_rig(), info)
	assert_eq(front.clip, &"dead")
	info.direction = Vector2.RIGHT
	info.meta[&"weapon"] = &"weapon.pistol"
	var rear := CombatFall.start(_rig(), info)
	assert_eq(rear.clip, &"dead_back")
	assert_lt(rear.duration / float(CombatFall.BEATS[rear.finish]), .9)
	info.knockback = 1.
	assert_eq(CombatFall.start(_rig(&"rig.sprinter"), info).clip, &"dead_blast")


func test_turn_along_a_low_obstacle_only_if_on_the_same_floor() -> void:
	var rig := _rig()
	var fence := StaticBody2D.new()
	fence.collision_layer = Layers.bit(Layers.Category.LOW, Layers.Level.STREET)
	var shape := CollisionShape2D.new()
	var bar := RectangleShape2D.new()
	bar.size = Vector2(10., 180.)
	shape.shape = bar
	fence.add_child(shape)
	fence.position.x = 21.
	add_child_autofree(fence)
	await wait_physics_frames(2)
	assert_gt(absf(CombatFall.clearance(rig, 0.)), .8)
	fence.collision_layer = Layers.bit(Layers.Category.LOW, Layers.Level.ROOF)
	await wait_physics_frames(2)
	assert_eq(CombatFall.clearance(rig, 0.), 0.)


func test_all_jointed_falls_keep_the_hips_connected() -> void:
	for id: StringName in [&"rig.sprinter", &"rig.shrieker", &"rig.human"]:
		for n: int in 5:
			var rig := _rig(id)
			var info := CombatFixture.hit(80.)
			info.direction = Vector2.RIGHT if n % 2 == 0 else Vector2.LEFT
			var fall := CombatFall.start(rig, info)
			for i: int in 24:
				fall._process(fall.duration / 24.)
				var centre := rig.socket(&"torso").position
				for key: StringName in [&"leg_l", &"leg_r"]:
					assert_lte(centre.distance_to(rig.socket(key).position), Units.m(.211))
