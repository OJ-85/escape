extends GutTest
## States of the infection, what they do, bites, breathing and saving, on the real player.

var _player: PlayerController = null
var _viral: ViralLoad = null
var _meter: MeterComponent = null
var _health: HealthComponent = null
var _tuning: TuningTable = Content.tuning(&"viral")


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(1)
	GameClock.set_time(1, 24.0)
	_player = _spawn()


func after_each() -> void:
	_tuning.clear_overrides()
	Services.save.reset()
	GameClock.reset()


func _spawn() -> PlayerController:
	var player: PlayerController = (
		(load("res://game/player/player.tscn") as PackedScene).instantiate() as PlayerController
	)
	add_child_autofree(player)
	_viral = ViralLoad.of(player)
	_meter = MeterComponent.of(player, MeterComponent.VIRAL_LOAD)
	_health = HealthComponent.of(player)
	return player


func _set_load(value: float) -> void:
	_meter.value = value
	_viral.refresh()


func _infected_hit(type: StringName, enemy: StringName = &"", blocked: bool = false) -> void:
	var info: DamageInfo = DamageInfo.create(5.0, type, null, &"infected")
	info.meta[&"enemy"] = enemy
	if blocked:
		info.meta[CombatDamage.META_BLOCKED] = true
	_health.apply_damage(info)


func test_every_threshold_is_crossed_in_both_directions() -> void:
	watch_signals(Events.progress)
	for index: int in range(1, ViralLoad.STATES.size()):
		var lower: StringName = ViralLoad.STATES[index - 1]
		var upper: StringName = ViralLoad.STATES[index]
		var threshold: float = _tuning.number("states.%s.from" % upper)
		_set_load(threshold - 0.5)
		assert_eq(_viral.state, lower, "just below %s" % upper)
		_set_load(threshold)
		assert_eq(_viral.state, upper, "at the threshold")
		var signal_name: String = "viral_state_changed"
		assert_signal_emitted_with_parameters(Events.progress, signal_name, [lower, upper])
		_set_load(threshold - 0.5)
		assert_eq(_viral.state, lower, "back below %s" % upper)
		assert_signal_emitted_with_parameters(Events.progress, signal_name, [upper, lower])


func test_a_jump_over_states_is_one_change() -> void:
	watch_signals(Events.progress)
	_set_load(80.0)
	assert_signal_emit_count(Events.progress, "viral_state_changed", 1)
	assert_true(_viral.is_at_least(ViralLoad.KIN))
	_set_load(0.0)
	assert_signal_emitted_with_parameters(
		Events.progress, "viral_state_changed", [ViralLoad.TURNING, ViralLoad.CLEAN]
	)


func test_effects_come_and_go_with_the_state() -> void:
	for effect: StringName in ViralLoad.EFFECTS:
		var plain: float = 1.0 if effect in ViralLoad.FACTORS else 0.0
		assert_eq(_viral.effect(effect), plain, "%s when clean" % effect)
	_set_load(80.0)
	assert_gt(_viral.effect(&"melee_damage"), 1.0)
	assert_gt(_viral.price_factor(), 1.0)
	assert_true(_viral.is_trade_refused())
	assert_gt(PlayerModifiers.total(_player.modifiers.stamina_regen), 1.0)
	_set_load(30.0)
	assert_false(_viral.is_trade_refused())
	assert_eq(PlayerModifiers.total(_player.modifiers.stamina_regen), 1.0)


## Takes exactly this much, whatever the difficulty takes off a hit.
func _hurt(amount: float) -> void:
	var whole: float = amount / RunMode.current().damage_taken()
	_health.apply_damage(DamageInfo.create(whole, DamageInfo.FIRE))


func test_maximum_health_falls_and_returns_without_healing() -> void:
	_hurt(50.0)
	_set_load(80.0)
	assert_almost_eq(_health.max_health, 75.0, 0.01)
	assert_almost_eq(_health.health, 37.5, 0.01, "keeps the share")
	_set_load(60.0)
	assert_almost_eq(_health.max_health, 100.0, 0.01)
	assert_almost_eq(_health.health, 50.0, 0.01)


func test_a_bite_adds_its_points_once_per_grip() -> void:
	var points: float = _tuning.number("bite.points")
	_infected_hit(DamageInfo.BITE)
	assert_almost_eq(_meter.value, points, 0.01)
	_infected_hit(DamageInfo.BITE)
	assert_almost_eq(_meter.value, points, 0.01, "the same grip")
	_viral.bites._physics_process(_tuning.number("bite.repeat_seconds"))
	_infected_hit(DamageInfo.BITE)
	assert_almost_eq(_meter.value, points * 2.0, 0.01)


func test_blocked_bites_and_plain_blows_do_not_infect() -> void:
	_infected_hit(DamageInfo.BITE, &"", true)
	_tuning.override("bite.chance_by_enemy", {"enemy.husk": 0.0})
	_infected_hit(DamageInfo.BLUNT, &"enemy.husk")
	assert_eq(_meter.value, 0.0)


func test_a_blow_of_a_husk_may_be_a_bite() -> void:
	_tuning.override("bite.chance_by_enemy", {"enemy.husk": 1.0})
	watch_signals(_viral.bites)
	_infected_hit(DamageInfo.BLUNT, &"enemy.husk")
	assert_signal_emitted(_viral.bites, "bitten")
	assert_almost_eq(_meter.value, _tuning.number("bite.points"), 0.01)


func test_den_air_infects_unless_a_filter_takes_it() -> void:
	var air: ViralAir = ViralAir.new()
	air.points_per_second = 2.0
	add_child_autofree(air)
	_viral.breath._physics_process(1.0)
	assert_almost_eq(_meter.value, 2.0, 0.01)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	inventory.give(ItemStack.create(&"item.respirator", 1))
	assert_true(inventory.equip(inventory.backpack, 0))
	_viral.breath._physics_process(_tuning.number("air.filter_seconds") / 2.0)
	assert_almost_eq(_meter.value, 2.0, 0.01, "the filter holds")
	assert_almost_eq(ViralBreath.filter_left(_viral.breath.respirator()), 0.5, 0.01)
	_viral.breath._physics_process(_tuning.number("air.filter_seconds"))
	_viral.breath._physics_process(1.0)
	assert_almost_eq(_meter.value, 4.0, 0.01, "a spent filter does not")
	inventory.give(ItemStack.create(&"item.respirator_filter", 1))
	assert_true(inventory.use(inventory.hotbar, 0) or inventory.use(inventory.backpack, 0))
	assert_true(_viral.breath.is_protected())


func test_a_new_filter_is_not_wasted() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	inventory.give(ItemStack.create(&"item.respirator", 1))
	var effect: ItemEffect = Extensions.pick(&"item_effects", &"change_filter").create()
	assert_false(effect.can_apply(_player, 1.0))


func test_air_stays_on_its_level_and_in_its_bounds() -> void:
	var air: ViralAir = ViralAir.new()
	add_child_autofree(air)
	assert_true(air.covers(Vector2.ZERO, Layers.Level.STREET))
	assert_false(air.covers(Vector2.ZERO, Layers.Level.ROOF))
	var corner: Vector2 = Vector2.ONE * Units.m(2.9)
	assert_true(air.covers(corner, Layers.Level.STREET))
	air.is_round = true
	assert_false(air.covers(corner, Layers.Level.STREET))


func test_a_full_load_kills_unless_treated_in_time() -> void:
	var seconds: float = _tuning.number("lost.seconds")
	_set_load(100.0)
	_viral.body._physics_process(seconds - 1.0)
	assert_false(_health.is_dead())
	_set_load(75.0)
	_viral.body._physics_process(2.0)
	assert_false(_health.is_dead(), "a suppressant came in time")
	_set_load(100.0)
	_viral.body._physics_process(seconds + 1.0)
	assert_true(_health.is_dead())


func test_sleeping_under_ultraviolet_light_lowers_the_load() -> void:
	_set_load(10.0)
	Events.hideout.slept.emit(&"home", 8.0)
	assert_almost_eq(_meter.value, 10.0, 0.01, "no lamp")
	LightSensor.of(_player).set_light(0.5, 1.0)
	Events.hideout.slept.emit(&"home", 8.0)
	assert_almost_eq(_meter.value, 10.0 - _tuning.number("uv_sleep.points"), 0.01)


func test_the_sun_burns_who_is_turning_but_does_not_kill() -> void:
	GameClock.set_time(1, 12.0)
	LightSensor.of(_player).set_light(1.0, 0.0)
	_set_load(60.0)
	_viral.body._physics_process(3.0)
	assert_eq(_health.health, 100.0)
	_set_load(80.0)
	var before: float = _health.health
	_viral.body._physics_process(0.1)
	_viral.body._physics_process(3.0)
	assert_lt(_health.health, before)
	for _tick: int in 200:
		_viral.body._physics_process(3.0)
	assert_almost_eq(_health.health, _tuning.number("daylight.leaves_health"), 0.01)


func test_state_and_health_survive_a_save() -> void:
	_set_load(80.0)
	_hurt(30.0)
	assert_true(Services.save.save_game(&"viral"))
	_set_load(0.0)
	watch_signals(Events.progress)
	assert_true(Services.save.load_game(&"viral"))
	_viral.refresh()
	assert_eq(_viral.state, ViralLoad.TURNING)
	assert_almost_eq(_health.max_health, 75.0, 0.01, "the lower maximum counts once")
	assert_almost_eq(_health.health, 45.0, 0.01)
	assert_signal_not_emitted(Events.progress, "viral_state_changed")


func test_a_mutation_works_only_above_its_threshold() -> void:
	assert_eq(_viral.pending_choice(), &"")
	_set_load(30.0)
	assert_eq(_viral.pending_choice(), ViralLoad.ATTUNED)
	assert_eq(ViralMutationDef.offered_by(ViralLoad.ATTUNED).size(), 3)
	_viral.choose(ViralMutationDef.find(&"mutation.cold_stride"))
	assert_eq(_viral.pending_choice(), &"", "picked once")
	assert_almost_eq(_viral.effect(&"speed"), 1.08, 0.001)
	_set_load(10.0)
	assert_eq(_viral.effect(&"speed"), 1.0, "sleeps when the load falls")
	_set_load(60.0)
	assert_almost_eq(_viral.effect(&"speed"), 1.08, 0.001, "and wakes again")


func test_mutations_survive_a_save() -> void:
	_set_load(30.0)
	var before: float = _viral.effect(&"sense_m")
	_viral.choose(ViralMutationDef.find(&"mutation.long_sense"))
	assert_gt(_viral.effect(&"sense_m"), before)
	assert_true(Services.save.save_game(&"viral"))
	_viral.mutations.clear()
	assert_true(Services.save.load_game(&"viral"))
	assert_eq(_viral.mutations[ViralLoad.ATTUNED], &"mutation.long_sense")


func test_knitting_flesh_closes_cuts() -> void:
	_set_load(30.0)
	_viral.choose(ViralMutationDef.find(&"mutation.knitting_flesh"))
	var wounds: CombatWounds = CombatWounds.of(_player)
	wounds.inflict(CombatWounds.BLEEDING)
	_viral.body._physics_process(4.0)
	assert_true(wounds.has(CombatWounds.BLEEDING))
	_viral.body._physics_process(1.5)
	assert_false(wounds.has(CombatWounds.BLEEDING))


func test_the_look_changes_in_both_directions_without_displacing_a_tool() -> void:
	var screen := ViralScreen.new()
	add_child_autofree(screen)
	var rig := _player.get_node(^"Visual") as ArtRig
	rig.hold(&"hand_r", &"sprite.weapons.crowbar")
	var tool := rig.socket(&"hand_r").get_child(-1) as Sprite2D
	for value: float in [0., 30., 60., 80., 100., 60., 0.]:
		_set_load(value)
		screen.snap()
		var pieces := screen._dress._pieces
		var expected := 0 if value == 0. else (3 if value >= 80. else 2)
		assert_eq(pieces.size(), expected)
		screen.snap()
		rig.advance(.1)
		assert_eq(pieces.size(), expected)
		for piece: Sprite2D in pieces:
			var joint := piece.get_parent() as Node2D
			assert_true(
				joint in [rig.socket(&"hand_l"), rig.socket(&"hand_r"), rig.socket(&"head")]
			)
			assert_eq(piece.global_position, joint.global_position)
			assert_almost_eq(piece.global_scale.x, Units.ART_SCALE, .001)
			assert_eq(piece.light_mask, rig.socket(&"head").light_mask)
			assert_true(piece.is_visible_in_tree())
		assert_true(tool.is_visible_in_tree() and not tool.is_queued_for_deletion())
	assert_false(screen._cover.visible)


func test_the_hood_follows_the_head_in_joint_and_rendered_poses() -> void:
	var rig := _player.get_node(^"Visual") as ArtRig
	var dress := ViralDress.new()
	dress.show_on(rig, ViralLoad.TURNING)
	var hood := dress._pieces[0]
	assert_eq(hood.texture, Assets.texture(&"sprite.viral.hood"))
	rig.paired_pose(&"warm_hands", .42)
	assert_eq(hood.global_position, rig.socket(&"head").global_position)
	rig.advance(.1)
	assert_eq(hood.global_position, rig.socket(&"head").global_position)
	dress.show_on(rig, ViralLoad.LOST)
	assert_false(hood.visible)
	assert_eq(dress._pieces[0].texture, Assets.texture(&"sprite.viral.split"))
	dress.clear()
	assert_true(dress._pieces.is_empty())


func test_quiet_eyes_can_keep_their_night_vision_and_body_changes() -> void:
	_set_load(100.)
	var screen := ViralScreen.new()
	add_child_autofree(screen)
	Settings.set_value(AccessFlash.SETTING, .2)
	screen.snap()
	assert_eq(screen._material.get_shader_parameter(&"pulse") as float, 0.)
	assert_gt(screen._material.get_shader_parameter(&"veins") as float, .99)
	Settings.set_value(ViralScreen.SETTING, 0.)
	screen.snap()
	for look: StringName in ViralScreen.LOOKS:
		var amount := screen._material.get_shader_parameter(look) as float
		if look == ViralScreen.HELPFUL:
			assert_gt(amount, .0)
		else:
			assert_eq(amount, .0)
	assert_eq(screen._dress._pieces.size(), 3)
	Settings.reset_to_default(ViralScreen.SETTING)
	Settings.reset_to_default(AccessFlash.SETTING)
