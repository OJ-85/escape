extends ScenarioTest
## The uniform fools the troops as long as the player behaves, and not a moment longer.

var disguise: PaperDisguise = null
var trooper: HumanUnit = null


func before_each() -> void:
	Content.tuning(&"humans").override("idle.wander_radius_m", 0.0)
	await open_sandbox("humans/yard")
	disguise = PaperDisguise.current(get_tree())
	HealthComponent.of(sandbox.player).invulnerable = true
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		node.queue_free()
	await seconds(0.1)
	assert_true(Factions.current(get_tree()).is_hostile(PaperDisguise.FACTION))


func after_each() -> void:
	Content.tuning(&"humans").clear_overrides()
	super()


func _wear() -> void:
	Debug.execute("disguise on")
	await seconds(0.2)
	assert_true(disguise.holds())


## Six metres above the player on open ground, looking down.
func _post_trooper() -> void:
	var at: Vector2 = sandbox.player.global_position + Vector2(0, -Units.m(6.0))
	trooper = HumanSystem.current(get_tree()).spawn(&"enemy.fca_trooper", at, Layers.Level.STREET)
	trooper.global_rotation = PI / 2.0
	await wait_physics_frames(3)


func _is_hunted() -> bool:
	return (trooper as Human).state == Human.State.FIGHT


func test_without_the_uniform_they_attack() -> void:
	await _post_trooper()
	assert_true(await bot.wait_until(_is_hunted, 5.0))


func test_a_contractor_who_behaves_is_left_alone() -> void:
	await _wear()
	await _post_trooper()
	await seconds(6.0)
	assert_false(_is_hunted())
	assert_true(disguise.is_watched())
	assert_eq(disguise.suspicion, 0.0)


func test_a_weapon_in_the_hand_gives_the_player_away_and_putting_it_back_helps() -> void:
	await _wear()
	Debug.execute("give fire_axe")
	Debug.execute("equip fire_axe")
	await _post_trooper()
	await seconds(1.0)
	assert_eq(disguise.fault, PaperConduct.WEAPON)
	assert_between(disguise.suspicion, 0.05, 0.9)
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	inventory.stow(inventory.hotbar, inventory.selected)
	await seconds(12.0)
	assert_eq(disguise.suspicion, 0.0)
	inventory.equip(inventory.backpack, _slot_of(inventory, &"item.fire_axe"))
	assert_true(await bot.wait_until(disguise.is_blown, 12.0))
	assert_true(await bot.wait_until(_is_hunted, 2.0))


func _slot_of(inventory: InventoryComponent, id: StringName) -> int:
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == id:
			return index
	return -1


func test_a_blow_in_plain_sight_ends_it_at_once() -> void:
	await _wear()
	await _post_trooper()
	Events.combat.attack_started.emit(sandbox.player, &"light")
	assert_true(disguise.is_blown())


func test_the_uniform_does_not_help_against_somebody_who_is_already_hunting() -> void:
	await _post_trooper()
	assert_true(await bot.wait_until(_is_hunted, 5.0))
	Debug.execute("disguise on")
	await seconds(0.3)
	assert_true(disguise.is_blown())
	assert_true(_is_hunted())


func test_it_holds_again_once_nobody_is_looking() -> void:
	Content.tuning(&"paper").override("blown.seconds", 2.0)
	await _wear()
	disguise.blow()
	await seconds(1.0)
	assert_false(disguise.holds())
	await seconds(1.6)
	Content.tuning(&"paper").clear_overrides()
	assert_true(disguise.holds())
	assert_eq(disguise.suspicion, 0.0)


func test_at_peace_the_witnesses_forgive_when_it_is_over() -> void:
	Factions.current(get_tree()).change(PaperDisguise.FACTION, 100)
	await _wear()
	await _post_trooper()
	disguise.blow()
	assert_true(trooper.is_provoked)
	disguise.reset()
	assert_false(trooper.is_provoked)
