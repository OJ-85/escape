extends GutTest
## Senses, reactions and state of a single infected, driven by hand.

const STREET: Layers.Level = Layers.Level.STREET

var _world: WorldRoot = null
var _system: InfectedSystem = null
var _prey: Node2D = null


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(1)
	GameClock.reset()
	GameClock.running = false
	GameClock.set_time(1, 0.0)
	_world = WorldRoot.new()
	add_child_autofree(_world)
	_system = InfectedSystem.current(get_tree())
	# These tests decide themselves when time passes.
	_system.set_physics_process(false)


func after_each() -> void:
	GameClock.reset()


func _spawn(id: StringName = &"enemy.husk", dormant: bool = false) -> Infected:
	return _system.spawn(id, Vector2.ZERO, STREET, &"", dormant)


func _add_prey(at: Vector2, level: Layers.Level = STREET) -> Node2D:
	_prey = ComponentFixture.entity(level)
	_prey.add_to_group(Groups.PLAYER)
	_prey.add_child(HealthComponent.new())
	_prey.add_child(LightSensor.new())
	_world.spawn(_prey, at, level)
	await wait_physics_frames(2)
	_system._refresh()
	# Lit by hand, because these tests run at night. It holds until the next frame.
	LightSensor.of(_prey).set_light(1.0, 0.0)
	return _prey


func _noise(at: Vector2, radius_m: float, team: StringName = &"") -> void:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.radius_m = radius_m
	noise.team = team
	Events.senses.noise_emitted.emit(noise)


func _hit(infected: Infected, amount: float, stagger: float, source: Node = null) -> void:
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, source, &"player")
	info.stagger = stagger
	info.level = STREET
	HealthComponent.of(infected).apply_damage(info)


func test_sees_only_inside_its_cone_and_range() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(Units.m(5), 0))
	assert_gt(infected.perception.notice_rate(prey), 0.0, "ahead")
	prey.position = Vector2(-Units.m(5), 0)
	assert_eq(infected.perception.notice_rate(prey), 0.0, "behind")
	prey.position = Vector2(-Units.m(0.8), 0)
	assert_eq(infected.perception.notice_rate(prey), 1.0, "behind but touching")
	prey.position = Vector2(Units.m(13), 0)
	assert_eq(infected.perception.notice_rate(prey), 0.0, "too far")


func test_the_dark_hides_prey() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(Units.m(8), 0))
	LightSensor.of(prey).set_light(0.0, 0.0)
	assert_eq(infected.perception.notice_rate(prey), 0.0)
	LightSensor.of(prey).set_light(1.0, 0.0)
	assert_gt(infected.perception.notice_rate(prey), 0.0)


func test_never_sees_another_level() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(Units.m(2), 0), Layers.Level.ROOF)
	assert_eq(infected.perception.notice_rate(prey), 0.0)


func test_a_rule_can_protect_a_target() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(Units.m(2), 0))
	_system.target_rules.append(func(_who: Infected, _target: Node2D) -> bool: return false)
	assert_eq(infected.perception.notice_rate(prey), 0.0)


func test_notices_close_prey_faster_than_distant_prey() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(Units.m(2), 0))
	var near: float = infected.perception.notice_rate(prey)
	prey.position = Vector2(Units.m(11), 0)
	assert_lt(infected.perception.notice_rate(prey), near)


func test_seeing_prey_long_enough_starts_a_chase() -> void:
	watch_signals(Events.senses)
	var infected: Infected = _spawn()
	await _add_prey(Vector2(Units.m(4), 0))
	infected.behaviour.think(0.1)
	assert_ne(infected.state, Infected.State.CHASE, "not at once")
	for step: int in 20:
		infected.behaviour.think(0.1)
	assert_eq(infected.state, Infected.State.CHASE)
	assert_signal_emitted_with_parameters(Events.senses, "player_noticed", [infected])


func test_noise_draws_it_but_not_from_its_own_kind_or_from_afar() -> void:
	var infected: Infected = _spawn()
	_noise(Vector2(Units.m(5), 0), 9.0, &"infected")
	assert_eq(infected.state, Infected.State.IDLE, "own kind")
	_noise(Vector2(Units.m(10), 0), 9.0)
	assert_eq(infected.state, Infected.State.IDLE, "out of earshot")
	_noise(Vector2(Units.m(5), 0), 9.0)
	assert_eq(infected.state, Infected.State.INVESTIGATE)


func test_only_a_loud_noise_wakes_the_dormant() -> void:
	GameClock.set_time(1, 12.0)
	var infected: Infected = _spawn(&"enemy.husk", true)
	_noise(Vector2(Units.m(8), 0), 9.0)
	assert_eq(infected.state, Infected.State.DORMANT, "faint")
	_noise(Vector2(Units.m(3), 0), 9.0)
	assert_eq(infected.state, Infected.State.INVESTIGATE, "loud")


func test_dormant_ones_sleep_by_day_and_rise_at_night() -> void:
	GameClock.set_time(1, 12.0)
	_system._refresh()
	var infected: Infected = _spawn(&"enemy.husk", true)
	for step: int in 30:
		infected.behaviour.think(1.0)
	assert_eq(infected.state, Infected.State.DORMANT)
	GameClock.set_time(1, 23.5)
	_system._refresh()
	for step: int in 30:
		infected.behaviour.think(1.0)
	assert_ne(infected.state, Infected.State.DORMANT)


func test_daylight_slows_it_only_where_the_sun_reaches() -> void:
	var infected: Infected = _spawn()
	assert_eq(infected.speed_scale(), 1.0, "night")
	GameClock.set_time(1, 12.0)
	_system._refresh()
	assert_almost_eq(infected.speed_scale(), infected.def.daylight_speed, 0.001, "outdoors")
	LightSensor.of(infected).set_light(0.0, 0.0)
	assert_eq(infected.speed_scale(), 1.0, "in the dark indoors")


func test_speed_modifiers_multiply() -> void:
	var infected: Infected = _spawn()
	infected.speed_modifiers.append(func() -> float: return 0.5)
	infected.speed_modifiers.append(func() -> float: return 0.5)
	assert_almost_eq(infected.speed_scale(), 0.25, 0.001)


func test_stagger_adds_up_and_ends() -> void:
	var infected: Infected = _spawn()
	_hit(infected, 5.0, 20.0)
	_hit(infected, 5.0, 20.0)
	assert_ne(infected.state, Infected.State.STAGGER)
	_hit(infected, 5.0, 20.0)
	assert_eq(infected.state, Infected.State.STAGGER)
	infected.behaviour.act(infected.def.stagger_seconds + 0.1)
	assert_ne(infected.state, Infected.State.STAGGER)


func test_its_combat_body_reacts_with_the_numbers_of_its_type() -> void:
	var husk: Infected = _spawn()
	var sprinter: Infected = _spawn(&"enemy.sprinter")
	assert_false(husk.reacts_to_hits, "only one of the two may react")
	for infected: Infected in [husk, sprinter]:
		_hit(infected, 5.0, 40.0)
	assert_ne(husk.state, Infected.State.STAGGER, "poise 50")
	assert_eq(sprinter.state, Infected.State.STAGGER, "poise 35")
	assert_eq(sprinter.speed_scale(), 0.0)


func test_broken_legs_slow_it_and_are_saved() -> void:
	var infected: Infected = _spawn()
	var info: DamageInfo = DamageInfo.create(40.0, DamageInfo.BLUNT, null, &"player")
	info.limb = CombatDamage.LEGS
	HealthComponent.of(infected).apply_damage(info)
	assert_lt(infected.speed_scale(), 0.5)
	var other: Infected = _spawn()
	other.load_state(infected.save_state())
	assert_lt(other.speed_scale(), 0.5)


func test_a_hit_from_behind_starts_a_chase() -> void:
	var infected: Infected = _spawn()
	var prey: Node2D = await _add_prey(Vector2(-Units.m(6), 0))
	_hit(infected, 5.0, 0.0, prey)
	assert_eq(infected.state, Infected.State.CHASE)
	assert_eq(infected.perception.target, prey)


func test_any_pain_wakes_the_dormant() -> void:
	var infected: Infected = _spawn(&"enemy.husk", true)
	_hit(infected, 5.0, 0.0)
	assert_eq(infected.state, Infected.State.INVESTIGATE)


func test_death_is_final_and_leaves_a_corpse_for_a_while() -> void:
	var infected: Infected = _spawn()
	_hit(infected, 1000.0, 0.0)
	assert_eq(infected.state, Infected.State.DEAD)
	infected.set_state(Infected.State.IDLE)
	assert_eq(infected.state, Infected.State.DEAD)
	assert_false(infected.is_in_group(Groups.INFECTED))
	assert_true(Services.save.is_destroyed((infected.get_node("Saveable") as Saveable).save_id))
	infected.advance(1000.0)
	assert_true(infected.is_queued_for_deletion())


func test_a_save_brings_it_back() -> void:
	var infected: Infected = _spawn(&"enemy.sprinter")
	_hit(infected, 10.0, 0.0)
	infected.global_position = Vector2(50, 60)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Services.save.capture()))
	infected.free()
	Services.save.restore(data)
	var found: Array[Node] = get_tree().get_nodes_in_group(Groups.INFECTED)
	assert_eq(found.size(), 1)
	var again: Infected = found[0] as Infected
	assert_eq(again.def.id, &"enemy.sprinter")
	assert_almost_eq(HealthComponent.of(again).health, 35.0, 0.001)
	assert_eq(again.global_position, Vector2(50, 60))
	assert_eq(again.home, Vector2.ZERO)


func test_detail_falls_with_distance() -> void:
	var infected: Infected = _spawn()
	await _add_prey(Vector2.ZERO)
	assert_eq(_system._detail_for(infected), InfectedSystem.Detail.FULL)
	infected.position.x = Units.m(45)
	assert_eq(_system._detail_for(infected), InfectedSystem.Detail.REDUCED)
	infected.position.x = Units.m(90)
	assert_eq(_system._detail_for(infected), InfectedSystem.Detail.MINIMAL)


func test_the_sprinter_tires() -> void:
	var infected: Infected = _spawn(&"enemy.sprinter")
	await _add_prey(Vector2(Units.m(10), 0))
	infected.perception.alert_to(_prey)
	infected.set_state(Infected.State.CHASE)
	var fresh: float = infected.behaviour.chase_speed()
	infected.behaviour.act(infected.def.param("burst_seconds") + 0.1)
	assert_lt(infected.behaviour.chase_speed(), fresh)
	infected.behaviour.act(infected.def.param("rest_seconds"))
	assert_eq(infected.behaviour.chase_speed(), fresh)


func test_prey_that_is_gone_is_no_target() -> void:
	var prey: Node2D = Node2D.new()
	prey.add_to_group(Groups.HUMAN)
	prey.add_to_group(Groups.ENTITY)
	_world.add_child(prey)
	_system._physics_process(0.0)
	assert_eq(_system.targets(), [prey] as Array[Node2D])
	prey.free()
	assert_true(_system.targets().is_empty())
