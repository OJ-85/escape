extends ScenarioTest
## The Den Mother: what light, noise and her brood do, and that the fight is won with the
## breakers and lost without them.

const SCHOOL: StringName = &"den.millrace.school"
const BELOW: Layers.Level = Layers.Level.BELOW


func _den() -> DenSystem:
	return DenSystem.current(get_tree())


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _open(weapon: String = "fire_axe") -> Infected:
	await open_sandbox("dens/school")
	Debug.execute("equip %s" % weapon)
	await bot.navigation_settled()
	return _of_kind(&"enemy.den_mother")[0]


func _of_kind(id: StringName) -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Infected).def_id == id:
			result.append(node as Infected)
	return result


func _is_lit(mother: Infected) -> bool:
	return (mother.behaviour as DenMotherBehaviour).is_in_light()


func _cell(cell: Vector2i) -> Vector2:
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	return place.cell_to_world(cell)


func _hit(mother: Infected, amount: float) -> float:
	var health: HealthComponent = HealthComponent.of(mother)
	var before: float = health.health
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, _player(), &"player")
	info.level = BELOW
	(mother.get_node("Hurtbox") as Hurtbox).receive(info)
	return before - health.health


func test_only_light_softens_her() -> void:
	var mother: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var in_the_dark: float = _hit(mother, 20.0)
	mother.global_position = _cell(Vector2i(11, 13))
	Debug.execute("den light")
	await seconds(0.3)
	assert_true(_is_lit(mother))
	assert_eq(mother.state, Infected.State.STAGGER, "the light dazes her")
	assert_gt(_hit(mother, 20.0), in_the_dark * 8.0)


func test_she_smashes_the_breaker_that_feeds_the_light() -> void:
	var mother: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	mother.global_position = _cell(Vector2i(11, 13))
	mother.behaviour.investigate(mother.global_position)
	DenBreaker.of_circuit(get_tree(), &"west").throw()
	assert_true(_den().power.is_live(&"west"))
	var is_out: Callable = func() -> bool: return not _den().power.is_live(&"west")
	assert_true(await bot.wait_until(is_out, 12.0), "sooner than it trips by itself")
	assert_false(_den().power.is_ready(&"west"), "and it has to rest")


func test_she_hears_what_she_does_not_see() -> void:
	var mother: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	_player().place(_cell(Vector2i(20, 12)), BELOW)
	await seconds(1.0)
	assert_eq(mother.state, Infected.State.DORMANT, "she sleeps through silence")
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	await seconds(0.3)
	var attacks: Callable = func() -> bool: return mother.state == Infected.State.ATTACK
	assert_true(await bot.wait_until(attacks, 10.0))
	assert_eq(mother.perception.valid_target(), _player())


func test_her_brood_comes_from_the_uncut_growths() -> void:
	var mother: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var growths: Array[Node] = get_tree().get_nodes_in_group(DenGrowth.GROUP)
	assert_eq(growths.size(), 3)
	(growths[0] as DenGrowth).cut(_player())
	var health: HealthComponent = HealthComponent.of(mother)
	health.apply_damage(DamageInfo.create(health.max_health * 0.3, DamageInfo.FALL))
	await seconds(0.2)
	assert_eq(_of_kind(&"enemy.den_brood").size(), 2, "one from each that is left")
	health.apply_damage(DamageInfo.create(health.max_health, DamageInfo.FALL))
	await seconds(0.3)
	assert_true(_den().state_of(SCHOOL).is_cleared, "with her everything dies")
	assert_eq(_of_kind(&"enemy.den_brood").size(), 0)


func test_she_heals_when_the_player_leaves() -> void:
	var mother: Infected = await _open()
	HealthComponent.of(mother).apply_damage(DamageInfo.create(200.0, DamageInfo.FALL))
	Debug.execute("den leave")
	await seconds(0.3)
	assert_false(_den().is_open())
	Debug.execute("den enter millrace.school")
	await seconds(0.3)
	var health: HealthComponent = HealthComponent.of(_of_kind(&"enemy.den_mother")[0])
	assert_eq(health.health, health.max_health)


func test_at_the_end_only_a_wall_opens_her() -> void:
	var mother: Infected = await _open()
	var mind: DenMotherBehaviour = mother.behaviour as DenMotherBehaviour
	var health: HealthComponent = HealthComponent.of(mother)
	HealthComponent.of(_player()).invulnerable = true
	mother.set_state(Infected.State.IDLE)
	health.apply_damage(DamageInfo.create(health.max_health * 0.7, DamageInfo.FALL))
	await seconds(0.2)
	assert_true(mind.is_dark())
	await seconds(20.0)
	for circuit: StringName in [&"west", &"middle", &"east"]:
		assert_false(_den().power.is_ready(circuit), "the wiring stays dead")
	var in_the_dark: float = _hit(mother, 10.0)
	mother.global_position = _cell(Vector2i(11, 13))
	mother.global_rotation = PI
	mind.start_special()
	assert_true(await bot.wait_until(mind.is_soft, 6.0), "she runs into the wall")
	assert_eq(mother.state, Infected.State.STAGGER)
	assert_gt(_hit(mother, 10.0), in_the_dark * 8.0)


func test_a_bot_that_uses_the_breakers_wins() -> void:
	var mother: Infected = await _open()
	Debug.execute("give bandage 3")
	InventoryComponent.of(_player()).equipment.add(ItemStack.create(&"item.respirator", 1))
	await DenMotherTactics.new(bot, _den(), mother).run(240.0)
	await seconds(0.5)
	assert_false(HealthComponent.of(_player()).is_dead(), "the bot lives")
	assert_true(_den().state_of(SCHOOL).is_cleared, "and the den is dead")


func test_a_bot_that_only_swings_loses() -> void:
	var mother: Infected = await _open()
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	assert_false(await bot.fight(mother, 180.0))
	assert_true(HealthComponent.of(_player()).is_dead())
	var health: HealthComponent = HealthComponent.of(mother)
	assert_gt(health.health, health.max_health * 0.5)


## Loading builds her mind anew. Once, a leftover of the old one stopped every hit from counting.
func test_she_can_still_be_hurt_after_loading() -> void:
	var mother: Infected = await _open()
	mother.load_state(mother.save_state())
	assert_eq(HealthComponent.of(mother).modifiers.size(), 2, "her body and her hide, once each")
	assert_gt(_hit(mother, 200.0), 0.0)
