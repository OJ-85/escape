extends ScenarioTest
## The Roost: what light, nests and distance do, and that the fight is won with the floodlights
## and lost without them.

const ROOF: Layers.Level = Layers.Level.ROOF


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _open(weapon: String = "fire_axe") -> Infected:
	await open_sandbox("brennock/roost")
	Debug.execute("equip %s" % weapon)
	await bot.navigation_settled()
	return _fight().find_alpha()


func _fight() -> RoostFight:
	return RoostFight.current(get_tree())


func _light(index: int = 0) -> RoostLight:
	return get_tree().get_nodes_in_group(RoostLight.GROUP)[index] as RoostLight


func _hit(alpha: Infected, amount: float) -> float:
	var health: HealthComponent = HealthComponent.of(alpha)
	var before: float = health.health
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, _player(), &"player")
	info.level = ROOF
	(alpha.get_node("Hurtbox") as Hurtbox).receive(info)
	return before - health.health


func test_only_light_opens_its_hide() -> void:
	var alpha: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	assert_eq(alpha.state, Infected.State.DORMANT)
	var in_the_dark: float = _hit(alpha, 20.0)
	assert_gt(in_the_dark, 0.0)
	alpha.global_position = _light().global_position + Vector2(40, 0)
	_light().switch_on()
	await seconds(0.4)
	assert_eq(alpha.state, Infected.State.STAGGER, "the light burns it")
	assert_gt(_hit(alpha, 20.0), in_the_dark * 4.0)
	await seconds(5.0)
	assert_false(_light().is_lit(), "it tears the cable")
	assert_false(_light().is_ready())


func test_it_pounces_and_the_mark_tells_where() -> void:
	var alpha: Infected = await _open()
	var health: HealthComponent = HealthComponent.of(_player())
	alpha.perception.alert_to(_player())
	alpha.set_state(Infected.State.CHASE)
	var mind: RoostAlphaBehaviour = alpha.behaviour as RoostAlphaBehaviour
	assert_true(await bot.wait_until(mind.is_flying, 15.0))
	assert_almost_eq(mind.landing().distance_to(_player().global_position), 0.0, 8.0)
	assert_eq(_hit(alpha, 50.0), 0.0, "nothing hits it in the air")
	_player().global_position += Vector2(-Units.m(3), 0)
	assert_true(await bot.wait_until(func() -> bool: return not mind.is_flying(), 3.0))
	assert_eq(health.health, health.max_health, "a step aside is enough")
	assert_true(await bot.wait_until(func() -> bool: return health.health < 100.0, 20.0), "or not")


func test_young_come_only_out_of_whole_nests() -> void:
	var alpha: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var nests: Array[Node] = get_tree().get_nodes_in_group(RoostNest.GROUP)
	assert_eq(nests.size(), 3)
	(nests[0] as RoostNest).tear()
	var health: HealthComponent = HealthComponent.of(alpha)
	health.apply_damage(DamageInfo.create(health.max_health * 0.3, DamageInfo.FALL))
	await seconds(0.2)
	assert_eq(RoostAlphaBehaviour.young_in(get_tree()).size(), 2)
	health.apply_damage(DamageInfo.create(health.max_health, DamageInfo.FALL))
	await seconds(0.3)
	assert_true(_fight().is_won)
	assert_eq(RoostAlphaBehaviour.young_in(get_tree()).size(), 0, "they do not outlive it")


func test_it_heals_when_the_player_leaves_the_deck() -> void:
	var alpha: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	_hit(alpha, 200.0)
	await seconds(0.5)
	assert_ne(alpha.state, Infected.State.DORMANT)
	_player().place(_player().global_position, Layers.Level.STREET)
	await seconds(Content.tuning(&"brennock").number("roost.reset_seconds") + 1.0)
	var health: HealthComponent = HealthComponent.of(alpha)
	assert_eq(health.health, health.max_health)
	assert_eq(alpha.state, Infected.State.DORMANT)


## Loading builds its mind anew. Once, a leftover of the old one stopped every hit from counting.
func test_it_can_still_be_hurt_after_loading() -> void:
	var alpha: Infected = await _open()
	alpha.load_state(alpha.save_state())
	assert_eq(HealthComponent.of(alpha).modifiers.size(), 2, "its body and its hide, once each")
	assert_gt(_hit(alpha, 200.0), 0.0)
	_fight().load_state(JSON.parse_string(JSON.stringify({"won": true})) as Dictionary)
	assert_true(_fight().is_won)


func test_a_bot_that_uses_the_lights_wins() -> void:
	var alpha: Infected = await _open()
	Debug.execute("give bandage 3")
	alpha.perception.alert_to(_player())
	alpha.set_state(Infected.State.CHASE)
	var started: int = Engine.get_physics_frames()
	await RoostTactics.new(bot, alpha).run(240.0)
	await seconds(0.5)
	var health: float = HealthComponent.of(_player()).health
	gut.p("%d s, health %d" % [(Engine.get_physics_frames() - started) / 60.0, health])
	assert_false(HealthComponent.of(_player()).is_dead(), "the bot lives")
	assert_true(_fight().is_won, "and the Roost is broken")


func test_a_bot_that_only_swings_loses() -> void:
	var alpha: Infected = await _open()
	alpha.perception.alert_to(_player())
	alpha.set_state(Infected.State.CHASE)
	assert_false(await bot.fight(alpha, 180.0))
	assert_true(HealthComponent.of(_player()).is_dead())
	var health: HealthComponent = HealthComponent.of(alpha)
	assert_gt(health.health, health.max_health * 0.4)
