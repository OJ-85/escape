extends ScenarioTest


func test_wear_fittings_and_repair_follow_the_current_stack() -> void:
	await open_sandbox("weapons/range")
	var hands := WeaponHands.of(sandbox.player)
	await seconds(.1)
	var mods := hands._motion._mods
	assert_not_null(mods)
	Debug.execute("wear 45")
	assert_eq(mods.wear, 1)
	Debug.execute("wear 20")
	assert_eq(mods.wear, 2)
	Debug.execute("mod laser_sight 0")
	Debug.execute("mod suppressor 1")
	assert_has(mods.fitted, &"mod.laser_sight")
	assert_has(mods.fitted, &"mod.suppressor")
	var info := DamageInfo.new()
	info.amount = 2
	info.meta[CombatDamage.META_MOVE] = MeleeMoveset.SHOVE
	mods._landed(sandbox.player, info)
	assert_false(mods.bloody)
	info.meta[CombatDamage.META_MOVE] = MeleeMoveset.LIGHT
	info.meta[CombatDamage.META_BLOCKED] = true
	mods._landed(sandbox.player, info)
	assert_false(mods.bloody)
	info.meta.erase(CombatDamage.META_BLOCKED)
	mods._landed(sandbox.player, info)
	assert_true(mods.bloody)
	Debug.execute("wear 100")
	assert_null(mods.coating)
	assert_false(mods.bloody)
	InventoryComponent.of(sandbox.player).select(1)
	await seconds(.1)
	assert_false(is_instance_valid(mods))
	assert_true(hands._motion._mods.fitted.is_empty())
	InventoryComponent.of(sandbox.player).select(0)
	await seconds(.1)
	assert_eq(hands._motion._mods.fitted.size(), 2)
	Debug.execute("mod none")
	assert_true(hands._motion._mods.fitted.is_empty())


func test_melee_marks_only_after_contact_and_clears_on_stow() -> void:
	await open_sandbox("player")
	var inventory := InventoryComponent.of(sandbox.player)
	inventory.pick_up(ItemStack.create(&"item.machete"))
	await seconds(.1)
	var hands := WeaponHands.of(sandbox.player)
	var mods := hands._motion._mods
	Debug.execute("mod shock_coil")
	Debug.execute("mod grip_tape 1")
	assert_has(mods.fitted, &"mod.shock_coil")
	assert_has(mods.fitted, &"mod.grip_tape")
	var dummy := (
		(load("res://game/combat/training_dummy.tscn") as PackedScene).instantiate() as Node2D
	)
	dummy.position = sandbox.player.position + sandbox.player.transform.x * Units.m(1)
	sandbox.player.get_parent().add_child(dummy)
	await wait_physics_frames(3)
	assert_true(MeleeAttacker.of(sandbox.player).attack_light())
	assert_false(mods.bloody)
	await seconds(.8)
	assert_true(mods.bloody)
	assert_not_null(mods.coating)
	inventory.select(inventory.selected + 1)
	await seconds(.1)
	assert_false(is_instance_valid(mods))
	assert_null(hands._motion._mods)
