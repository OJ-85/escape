extends HumansScenario
## People who have had enough, what they leave behind, and the Choir that never gives up.


func _hit(human: HumanUnit, amount: float) -> void:
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.FALL, sandbox.player, &"player")
	human.health.apply_damage(info)


func _one_who_surrenders() -> Human:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	var human: Human = add(&"enemy.scavenger_gunman", Vector2(1, 0)) as Human
	human.traits.surrender_chance = 1.0
	_hit(human, 45.0)
	return human


func after_each() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.scavenger_gunman") as EnemyDef
	HumanTraits.of(def).surrender_chance = def.params["surrender_chance"]
	super()


func test_one_who_surrenders_can_be_spared_and_leaves_for_good() -> void:
	var human: Human = await _one_who_surrenders()
	assert_eq(human.state, Human.State.SURRENDER)
	assert_false(human.system.is_foe(human, sandbox.player))
	await seconds(2.0)
	assert_eq(player_health().health, 100.0, "it does not fight any more")
	assert_true(await bot.walk_to(human.global_position, 34.0))
	await hold(&"interact", 1.0)
	assert_eq(human.state, Human.State.FLEE)
	var id: StringName = human.saveable.save_id
	var gone: Callable = func() -> bool:
		return get_tree().get_nodes_in_group(HumanSystem.UNITS).is_empty()
	assert_true(await until(gone, 25.0))
	assert_true(Services.save.is_destroyed(id))


func test_a_wounded_one_runs_from_infected() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var human: Human = add(&"enemy.scavenger", Vector2(2, 0)) as Human
	var husk: Infected = add_infected(&"enemy.husk", Vector2(-1, 0))
	await seconds(0.1)
	human.health.apply_damage(DamageInfo.create(50.0, DamageInfo.FALL, husk, &"infected"))
	assert_eq(human.state, Human.State.FLEE)
	var before: float = human.global_position.distance_to(husk.global_position)
	await seconds(2.5)
	if is_instance_valid(human):
		assert_gt(human.global_position.distance_to(husk.global_position), before + 64.0)


func test_the_dead_leave_things_and_the_weapon_only_once() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var human: Human = add(&"enemy.scavenger_gunman", Vector2(2, 0)) as Human
	var before: Array = human.traits.drops
	human.traits.drops = [
		{"item": "item.pistol", "held": true}, {"item": "item.pistol_rounds", "min": 2, "max": 3}
	]
	human.brain.morale.surrender(sandbox.player)
	assert_eq(sandbox.world.find_children("*", "ItemPickup", true, false).size(), 1)
	human.health.apply_damage(DamageInfo.create(500.0, DamageInfo.FALL))
	human.traits.drops = before
	var left: Array[Node] = sandbox.world.find_children("*", "ItemPickup", true, false)
	assert_eq(left.size(), 2)
	var gun: ItemStack = (left[0] as ItemPickup).stack
	assert_eq(gun.item_id, &"item.pistol")
	assert_between(WeaponStack.of(gun).condition(), 0.1, 0.7)


func test_infected_leave_an_acolyte_alone_and_come_when_it_calls() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	player_health().invulnerable = true
	var acolyte: Human = add(&"enemy.choir_acolyte", Vector2(5, 0)) as Human
	var husk: Infected = add_infected(&"enemy.husk", Vector2(14, 10))
	husk.global_rotation = 0.0
	await seconds(1.5)
	assert_eq(acolyte.state, Human.State.IDLE, "the Choir is not hostile by itself")
	assert_false(husk.system.may_target(husk, acolyte))
	assert_false(acolyte.system.is_foe(acolyte, husk))
	_hit(acolyte, 1.0)
	assert_true(await until(func() -> bool: return acolyte.brain.chant.is_going(), 4.0))
	assert_true(
		await until(func() -> bool: return husk.state != Infected.State.IDLE, 5.0), "it comes"
	)


func test_a_stagger_silences_the_call() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	var acolyte: Human = add(&"enemy.choir_acolyte", Vector2(5, 0)) as Human
	_hit(acolyte, 1.0)
	assert_true(await until(func() -> bool: return acolyte.brain.chant.is_going(), 4.0))
	watch_signals(Events.senses)
	CombatBody.of(acolyte).stagger(0.5)
	assert_false(acolyte.brain.chant.is_going())
