extends ScenarioTest
## The Foreman: what cracks his plate, what he does about open valves, and that the fight is won
## with the machines and lost without them.

const REFINERY: StringName = &"den.stacks.refinery"
const BELOW: Layers.Level = Layers.Level.BELOW


func _den() -> DenSystem:
	return DenSystem.current(get_tree())


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _open() -> Infected:
	await open_sandbox("stacks/refinery")
	# The far end of the hall is loaded only when the player comes in.
	_player().place(_cell(Vector2i(10, 14)), BELOW)
	WorldStreamer.current(get_tree()).load_now(_player().global_position)
	Debug.execute("equip fire_axe")
	await bot.navigation_settled()
	return _foreman()


func _foreman() -> Infected:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Infected).def_id == &"enemy.foreman":
			return node as Infected
	return null


func _mind(boss: Infected) -> ForemanBehaviour:
	return boss.behaviour as ForemanBehaviour


func _cell(cell: Vector2i) -> Vector2:
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	return place.cell_to_world(cell)


func _hit(boss: Infected, amount: float, machine: StringName = &"") -> float:
	var health: HealthComponent = HealthComponent.of(boss)
	var before: float = health.health
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, _player(), &"player")
	info.level = BELOW
	if machine != &"":
		info.meta[IndustrialThing.META] = machine
	(boss.get_node("Hurtbox") as Hurtbox).receive(info)
	return before - health.health


func _valve(line: StringName) -> IndustrialValve:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is IndustrialValve and (node as IndustrialValve).line == line:
			return node as IndustrialValve
	return null


func test_only_machines_crack_his_plate() -> void:
	var boss: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var on_plate: float = _hit(boss, 20.0)
	_hit(boss, 1.0, &"shock")
	assert_false(_mind(boss).is_cracked(), "current runs off the steel")
	_hit(boss, 80.0, &"blast")
	await seconds(0.1)
	assert_true(_mind(boss).is_cracked())
	assert_eq(boss.state, Infected.State.STAGGER, "it dazes him")
	assert_gt(_hit(boss, 20.0), on_plate * 8.0)
	await seconds(boss.def.param("cracked_s") + 0.5)
	assert_false(_mind(boss).is_cracked(), "he pulls it shut")
	assert_gt(_hit(boss, 20.0), on_plate, "but a gap stays")


func test_he_shuts_an_open_valve_and_the_gas_catches_him() -> void:
	var boss: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	assert_eq(boss.state, Infected.State.DORMANT)
	var valve: IndustrialValve = _valve(&"north")
	valve.turn()
	var is_there: Callable = func() -> bool:
		return boss.global_position.distance_to(valve.global_position) < Units.m(3.0)
	assert_true(await bot.wait_until(is_there, 20.0), "he comes for it")
	await seconds(3.0)
	IndustrialLeak.ignite_at(get_tree(), _cell(Vector2i(27, 5)), BELOW)
	await seconds(0.4)
	assert_true(_mind(boss).is_cracked())
	var is_shut: Callable = func() -> bool: return not valve.plant.is_open(&"north")
	assert_true(await bot.wait_until(is_shut, 15.0), "and shuts it in the end")


func test_the_load_of_the_crane_cracks_it_too() -> void:
	var boss: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var crane: IndustrialCrane = (
		get_tree().get_first_node_in_group(IndustrialCrane.GROUP) as IndustrialCrane
	)
	await bot.wait_until(func() -> bool: return crane.release(), 5.0)
	var is_cracked: Callable = func() -> bool:
		if not _mind(boss).is_cracked():
			boss.global_position = crane.load_position()
		return _mind(boss).is_cracked()
	assert_true(await bot.wait_until(is_cracked, 5.0))


func test_the_slam_reaches_all_around_him() -> void:
	var boss: Infected = await _open()
	_player().place(_cell(Vector2i(24, 14)), BELOW)
	boss.global_position = _cell(Vector2i(27, 14))
	boss.perception.alert_to(_player())
	boss.set_state(Infected.State.CHASE)
	_mind(boss).start_special()
	var health: HealthComponent = HealthComponent.of(_player())
	var before: float = health.health
	await seconds(boss.def.param("special_windup_s") * 0.6)
	assert_eq(health.health, before, "there is a moment to step out")
	await seconds(boss.def.param("special_windup_s") * 0.6)
	assert_lt(health.health, before)


func test_without_his_plate_he_runs_until_he_is_out_of_breath() -> void:
	var boss: Infected = await _open()
	var health: HealthComponent = HealthComponent.of(boss)
	HealthComponent.of(_player()).invulnerable = true
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	boss.perception.alert_to(_player())
	boss.set_state(Infected.State.CHASE)
	var pace: float = boss.behaviour.chase_speed()
	health.apply_damage(DamageInfo.create(health.max_health * 0.7, DamageInfo.FALL))
	await seconds(0.2)
	assert_true(_mind(boss).is_bare())
	assert_gt(boss.behaviour.chase_speed(), pace * 1.3)
	for line: StringName in [&"north", &"south"]:
		var valve: IndustrialValve = _valve(line)
		assert_true(valve.plant.is_open(line), "he opens every valve")
		assert_true(valve.plant.is_live(StringName("arc_" + line)), "and the cables spit")
	var before: float = _hit(boss, 10.0)
	var is_spent: Callable = func() -> bool:
		# Always out of his reach, so that he has to run.
		if boss.global_position.distance_to(_player().global_position) < Units.m(4.5):
			var is_west: bool = _player().global_position.x < _cell(Vector2i(17, 14)).x
			_player().place(_cell(Vector2i(24 if is_west else 10, 14)), BELOW)
		return boss.state == Infected.State.STAGGER
	assert_true(await bot.wait_until(is_spent, 30.0), "he has to breathe")
	assert_gt(_hit(boss, 10.0), before * 2.0)
	assert_true(_valve(&"north").plant.is_open(&"north"), "he no longer minds the valves")


func test_a_bot_that_uses_the_machines_wins() -> void:
	var boss: Infected = await _open()
	Debug.execute("give bandage 3")
	InventoryComponent.of(_player()).equipment.add(ItemStack.create(&"item.respirator", 1))
	await ForemanTactics.new(bot, boss).run(300.0)
	await seconds(0.5)
	assert_false(HealthComponent.of(_player()).is_dead(), "the bot lives")
	assert_true(_den().state_of(REFINERY).is_cleared, "and the den is dead")


func test_a_bot_that_only_swings_loses() -> void:
	var boss: Infected = await _open()
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	assert_false(await bot.fight(boss, 180.0))
	assert_true(HealthComponent.of(_player()).is_dead())
	var health: HealthComponent = HealthComponent.of(boss)
	assert_gt(health.health, health.max_health * 0.5)


## Loading builds his mind anew. Once, a leftover of the old one stopped every hit from counting.
func test_he_can_still_be_hurt_after_loading() -> void:
	var boss: Infected = await _open()
	boss.load_state(boss.save_state())
	await seconds(0.1)
	assert_eq(HealthComponent.of(boss).modifiers.size(), 2, "his body and his plate, once each")
	assert_eq(boss.find_children("*", "ForemanRing", false, false).size(), 1)
	assert_gt(_hit(boss, 200.0), 0.0)
	_hit(boss, 80.0, &"load")
	assert_true(_mind(boss).is_cracked())
	await seconds(0.1)
	var rigs: Array[Node] = boss.find_children("*", "ForemanRig", true, false)
	assert_eq(rigs.size(), 1)
	assert_true((rigs[0] as ForemanRig).shows_open_plate(), "and it shows")
