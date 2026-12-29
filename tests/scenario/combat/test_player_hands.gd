extends ScenarioTest
## What the player holds decides how the player fights, and medicine treats wounds.


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(sandbox.player)


func _melee() -> MeleeAttacker:
	return MeleeAttacker.of(sandbox.player)


func _hold(id: StringName, count: int = 1) -> void:
	_inventory().give(ItemStack.create(id, count))
	for index: int in _inventory().hotbar.size():
		var stack: ItemStack = _inventory().hotbar.at(index)
		if stack != null and stack.item_id == id:
			_inventory().select(index)
			return
	for index: int in _inventory().backpack.size():
		var stack: ItemStack = _inventory().backpack.at(index)
		if stack != null and stack.item_id == id:
			_inventory().equip(_inventory().backpack, index)
			return


func test_the_weapon_in_the_hand_decides_the_moves() -> void:
	await open_sandbox("player")
	assert_eq(_melee().moveset.number(&"light", "damage"), 8.0, "fists")
	_hold(&"item.fire_axe")
	assert_eq(_melee().moveset.type, DamageInfo.SLASH)
	assert_gt(_melee().moveset.number(&"light", "damage"), 20.0)
	_inventory().select(_inventory().selected + 1)
	assert_eq(_melee().moveset.number(&"light", "damage"), 8.0, "an empty hand is a fist")


func test_every_weapon_has_moves_and_a_picture() -> void:
	for def: ContentDef in Content.items.all():
		if (def as ItemDef).category != &"weapon":
			continue
		var moves: StringName = CombatHands.moveset_for(ItemStack.create(def.id, 1))
		assert_ne(moves, &"unarmed", def.id)
		assert_not_null(MeleeMoveset.tuned(moves), def.id)
		var picture: String = String(def.id).replace("item.", "sprite.weapons.")
		assert_true(Assets.has(StringName(picture)), picture)


func test_a_bandage_is_used_and_not_swung() -> void:
	await open_sandbox("player")
	_hold(&"item.bandage", 2)
	CombatWounds.of(sandbox.player).inflict(CombatWounds.BLEEDING)
	watch_signals(_melee())
	await press(&"attack_light")
	assert_false(CombatWounds.of(sandbox.player).has(CombatWounds.BLEEDING))
	assert_eq(_inventory().count_of(&"item.bandage"), 1)
	assert_signal_not_emitted(_melee(), "move_started")
	await press(&"shove")
	assert_signal_emitted(_melee(), "move_started")


func test_a_splint_mends_a_fracture_and_is_not_wasted() -> void:
	await open_sandbox("player")
	_hold(&"item.splint", 2)
	await press(&"attack_light")
	assert_eq(_inventory().count_of(&"item.splint"), 2, "nothing is broken")
	CombatWounds.of(sandbox.player).inflict(CombatWounds.FRACTURE)
	await press(&"attack_light")
	assert_false(CombatWounds.of(sandbox.player).has(CombatWounds.FRACTURE))
	assert_eq(_inventory().count_of(&"item.splint"), 1)


func test_the_first_weapon_found_goes_into_the_hand() -> void:
	await open_sandbox("player")
	_inventory().pick_up(ItemStack.create(&"item.bandage", 1))
	assert_null(_inventory().held(), "medicine goes into the backpack")
	_inventory().pick_up(ItemStack.create(&"item.fire_axe", 1))
	assert_eq(_inventory().held().item_id, &"item.fire_axe")
	_inventory().pick_up(ItemStack.create(&"item.claw_hammer", 1))
	assert_eq(_inventory().held().item_id, &"item.fire_axe", "the hand keeps what it has")
