extends ScenarioTest
## What the player sees and hears of a fight: charge, refusal, broken legs and the closer view.

const START: Vector2 = Vector2(-800, -400)

var _effects: Array[StringName] = []


func before_each() -> void:
	_effects.clear()


func _open() -> void:
	await open_sandbox("infected/yard")
	Debug.execute("infected kill")
	Debug.execute("god")
	(bot.player as PlayerController).place(START, Layers.Level.STREET)
	Events.fx.effect_requested.connect(_on_effect)
	await seconds(0.3)


func after_each() -> void:
	if Events.fx.effect_requested.is_connected(_on_effect):
		Events.fx.effect_requested.disconnect(_on_effect)
	Settings.reset_to_default(CombatCamera.SETTING)
	super.after_each()


func _on_effect(id: StringName, _at: Vector2, _level: Layers.Level, _options: Dictionary) -> void:
	_effects.append(id)


func _husk(at: Vector2) -> Infected:
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", at, Layers.Level.STREET
	)
	await wait_physics_frames(2)
	return husk


func test_a_charge_pulls_back_and_says_when_it_is_full() -> void:
	await _open()
	var rig: ArtRig = bot.player.get_node("Visual") as ArtRig
	var hand: Node2D = rig.socket(&"hand_r")
	var rest: float = hand.position.x
	Input.action_press(&"attack_heavy")
	await seconds(MeleeAttacker.of(bot.player).charge_seconds() * 0.9)
	# Without a display nothing is on screen, so nobody else moves the parts.
	rig.advance(0.0)
	assert_lt(hand.position.x, rest - 3.0, "the hand is drawn back")
	assert_does_not_have(_effects, CombatFeedback.READY_FX)
	await seconds(MeleeAttacker.of(bot.player).charge_seconds() * 0.2)
	assert_eq(_effects.count(CombatFeedback.READY_FX), 1)
	Input.action_release(&"attack_heavy")
	await seconds(0.1)
	assert_true(MeleeAttacker.of(bot.player).is_busy())


func test_an_attack_without_breath_is_refused_in_the_open() -> void:
	await _open()
	var refused: Array[Node] = []
	(Events.domain(&"melee") as MeleeEvents).refused.connect(
		func(who: Node) -> void: refused.append(who), CONNECT_ONE_SHOT
	)
	MeterComponent.of(bot.player, MeterComponent.STAMINA).value = 1.0
	await hold(&"attack_light", 0.05)
	assert_eq(refused, [bot.player] as Array[Node])


func test_broken_legs_put_it_on_its_belly() -> void:
	await _open()
	var husk: Infected = await _husk(START + Vector2(26, 0))
	husk.rotation = PI
	husk.perception.alert_to(bot.player)
	husk.set_state(Infected.State.CHASE)
	var melee: MeleeAttacker = MeleeAttacker.of(bot.player)
	melee.moveset = MeleeMoveset.tuned(&"pipe")
	bot.player.global_rotation = 0.0
	melee.aim_limb = CombatDamage.LEGS
	var info: DamageInfo = melee.moveset.damage_info(MeleeMoveset.HEAVY, bot.player, &"player")
	info.meta[CombatDamage.META_AIM_LIMB] = CombatDamage.LEGS
	(husk.get_node("Hurtbox") as Hurtbox).receive(info)
	assert_true(husk.is_crawling(), "one heavy blow does it")
	assert_ne(husk.state, Infected.State.DEAD, "and does not kill")
	assert_false(husk.behaviour.is_in_the_way(), "one can step over it")
	await seconds(1.5)
	(bot.player as PlayerController).place(START + Vector2(-200, 0), Layers.Level.STREET)
	husk.perception.alert_to(bot.player)
	husk.set_state(Infected.State.CHASE)
	await seconds(0.5)
	var from: Vector2 = husk.global_position
	await seconds(1.0)
	var speed: float = Units.to_metres(husk.global_position.distance_to(from))
	assert_between(speed, 0.1, husk.def.chase_speed_mps * 0.45, "it still comes, slowly")
	var rig: ArtRig = husk.rig()
	for step: int in 30:
		rig.advance(1.0 / 60.0)
	assert_lt(rig.socket(&"leg_l").position.x, Units.m(-0.25), "its legs trail behind")
	var saved: Dictionary = husk.save_state()
	var again: Infected = await _husk(START + Vector2(300, 0))
	again.load_state(saved)
	assert_true(again.is_crawling(), "a save does not heal it")


func test_the_view_comes_closer_in_a_fight_and_goes_back() -> void:
	await _open()
	var camera: PlayerCamera = (bot.player as PlayerController).camera
	var usual: float = camera.target_zoom()
	var husk: Infected = await _husk(START + Vector2(60, 0))
	husk.perception.alert_to(bot.player)
	husk.set_state(Infected.State.CHASE)
	await seconds(3.0)
	assert_almost_eq(camera.target_zoom() / usual, 30.0 / 22.0, 0.05)
	Settings.set_value(CombatCamera.SETTING, false)
	await seconds(4.0)
	assert_almost_eq(camera.target_zoom(), usual, 0.02, "the setting turns it off")
	Settings.set_value(CombatCamera.SETTING, true)
	await seconds(3.0)
	assert_gt(camera.target_zoom(), usual * 1.2)
	husk.queue_free()
	await seconds(7.0)
	assert_almost_eq(camera.target_zoom(), usual, 0.02, "nobody left")
