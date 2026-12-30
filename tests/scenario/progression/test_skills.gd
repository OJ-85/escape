extends ScenarioTest
## The player learns by doing, picks a perk with buttons only, and every perk works.

var _system: ProgressionSystem:
	get:
		return ProgressionSystem.current(get_tree())


func before_each() -> void:
	await open_sandbox("progression/progression")


func after_each() -> void:
	GameClock.reset()
	super()


## Sends a real event, because menus listen to events and not to action states.
func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(3)


func _perk(id: String) -> void:
	assert_eq(Debug.execute("perk " + id), "Taken")


func _husk(at: Vector2) -> Infected:
	return InfectedSystem.current(get_tree()).spawn(&"enemy.husk", at, Layers.Level.STREET)


func _hit(target: Node, amount: float) -> void:
	HealthComponent.of(target).apply_damage(
		DamageInfo.create(amount, DamageInfo.BLUNT, bot.player, &"player")
	)


func test_fighting_teaches_force() -> void:
	var husk: Infected = _husk(Vector2(120, 0))
	Debug.execute("god")
	assert_true(await bot.fight(husk, 40.0, 0.5))
	var share: float = ProgressionSystem.tuning().number("experience.force.per_damage")
	share += ProgressionSystem.tuning().number("experience.force.per_enemy_health")
	assert_almost_eq(_system.experience_in(&"force"), husk.def.health * share, 0.5)


func test_searching_teaches_wits_only_once() -> void:
	var shelf: Node = sandbox.find_children("*", "LootContainer", true, false)[0]
	for _time: int in 2:
		assert_true(await bot.use(shelf))
		await _tap(&"ui_cancel")
		await seconds(0.3)
	assert_eq(
		_system.experience_in(&"wits"), ProgressionSystem.tuning().number("experience.wits.search")
	)


func test_a_perk_is_picked_in_the_pause_menu() -> void:
	Debug.execute("skill agility 1")
	await bot.press(&"pause")
	await _tap(&"ui_tab_next")
	var page: SkillsPage = get_tree().root.find_children("*", "SkillsPage", true, false)[0]
	for _step: int in 6:
		if page.is_visible_in_tree():
			break
		await _tap(&"ui_tab_next")
	assert_true(page.is_visible_in_tree())
	assert_eq(get_viewport().gui_get_focus_owner(), page.card_of(&"perk.long_wind"))
	await _tap(&"ui_accept")
	assert_false(_system.has_perk(&"perk.long_wind"), "it asks first")
	await _tap(&"ui_up")
	await _tap(&"ui_accept")
	assert_true(_system.has_perk(&"perk.long_wind"))
	await _tap(&"ui_down")
	await _tap(&"ui_accept")
	assert_false(_system.has_perk(&"perk.soft_steps"))
	await _tap(&"ui_cancel")
	assert_true(
		await bot.wait_until(func() -> bool: return GameFlow.state == GameFlow.State.PLAYING, 2.0)
	)


func test_agility_perks() -> void:
	var player: PlayerController = bot.player as PlayerController
	var cost: float = PlayerModifiers.total(player.modifiers.stamina_cost)
	var regen: float = PlayerModifiers.total(player.modifiers.stamina_regen)
	_perk("long_wind")
	assert_almost_eq(PlayerModifiers.total(player.modifiers.stamina_cost), cost * 0.85, 0.001)
	_perk("second_wind")
	assert_almost_eq(PlayerModifiers.total(player.modifiers.stamina_regen), regen * 1.3, 0.001)


func test_the_long_jump_and_soft_steps() -> void:
	var walk: float = Content.tuning(&"player").number("walk.noise_scale")
	_perk("soft_steps")
	assert_lt(Content.tuning(&"player").number("walk.noise_scale"), walk)
	assert_false(TraversalComponent.of(bot.player).has_long_jump)
	_perk("long_jump")
	assert_true(TraversalComponent.of(bot.player).has_long_jump)
	sandbox.queue_free()
	await wait_physics_frames(2)
	assert_eq(Content.tuning(&"player").number("walk.noise_scale"), walk, "the next run is fresh")


func test_heavy_hands_and_iron_guard() -> void:
	var melee: MeleeAttacker = MeleeAttacker.of(bot.player)
	melee.attack_light()
	var before: float = melee.moveset.damage_scale
	await seconds(1.5)
	_perk("heavy_hands")
	for _time: int in 2:
		melee.attack_light()
		assert_almost_eq(melee.moveset.damage_scale, before * 1.15, 0.001, "and never adds up")
		await seconds(1.5)
	var cost: float = Content.tuning(&"combat").number("block.stamina_per_damage")
	_perk("iron_guard")
	var now: float = Content.tuning(&"combat").number("block.stamina_per_damage")
	assert_almost_eq(now, cost * 0.6, 0.001)


func test_thick_skin_and_adrenaline() -> void:
	_perk("thick_skin")
	var health: HealthComponent = HealthComponent.of(bot.player)
	var taken: float = health.apply_damage(DamageInfo.create(10.0, DamageInfo.FALL))
	assert_almost_eq(taken / RunMode.current().damage_taken(), 8.8, 0.01)
	_perk("adrenaline")
	var stamina: MeterComponent = MeterComponent.of(bot.player, MeterComponent.STAMINA)
	stamina.value = 10.0
	_hit(_husk(Vector2(300, 200)), 1000.0)
	assert_almost_eq(stamina.value, 35.0, 0.5)


func test_wits_perks() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(bot.player)
	var slots: int = inventory.backpack.size()
	_perk("deep_pockets")
	assert_eq(inventory.backpack.size(), slots + inventory.backpack.columns)
	_perk("field_medic")
	var health: HealthComponent = HealthComponent.of(bot.player)
	health.health = 20.0
	inventory.give(ItemStack.create(&"item.bandage", 1))
	assert_true(inventory.use_best_healing())
	var amount: float = 0.0
	for effect: Dictionary in (Content.items.get_def(&"item.bandage") as ItemDef).use_effects:
		if effect["effect"] == "heal":
			amount += effect["amount"] as float
	assert_gt(amount, 0.0)
	assert_almost_eq(health.health, 20.0 + amount * 1.35, 0.5)


func test_steady_hands_and_caretaker() -> void:
	var zone: float = Content.tuning(&"loot").number("lock.zone")
	_perk("steady_hands")
	assert_gt(Content.tuning(&"loot").number("lock.zone"), zone)
	var jams: float = Content.tuning(&"weapons").number("wear.jam_chance")
	_perk("caretaker")
	assert_lt(Content.tuning(&"weapons").number("wear.jam_chance"), jams)
