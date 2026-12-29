extends GutTest
## Wear, repair, rounds and mods of one weapon.

var _inventory: InventoryComponent = null


func before_each() -> void:
	Rng.seed_run(1)
	var owner_entity: Node2D = ComponentFixture.entity()
	_inventory = InventoryComponent.new()
	owner_entity.add_child(_inventory)
	add_child_autofree(owner_entity)


func _weapon(id: StringName) -> WeaponStack:
	return WeaponStack.of(ItemStack.create(id))


func _mod(id: StringName) -> WeaponModDef:
	return Content.registry(&"weapon_mods").get_def(id) as WeaponModDef


func test_only_weapons_are_weapons() -> void:
	assert_null(WeaponStack.of(null))
	assert_null(WeaponStack.of(ItemStack.create(&"item.bandage")))
	assert_eq(_weapon(&"item.pistol").def.id, &"weapon.pistol")


func test_a_weapon_weakens_only_when_worn_and_breaks_once() -> void:
	var bat: WeaponStack = _weapon(&"item.baseball_bat")
	assert_eq(bat.power(), 1.0)
	assert_false(bat.wear(bat.def.durability * 0.4))
	assert_almost_eq(bat.condition(), 0.6, 0.001)
	assert_eq(bat.power(), 1.0, "still as good as new")
	bat.wear(bat.def.durability * 0.35)
	assert_almost_eq(bat.power(), 0.8, 0.001, "half way to worn out")
	assert_true(bat.wear(1000.0), "this breaks it")
	assert_true(bat.is_broken())
	assert_false(bat.wear(1.0), "it cannot break twice")
	assert_eq(bat.power(), WeaponStack.tuning().number("wear.broken_damage"))


func test_jams_begin_when_a_gun_is_badly_worn() -> void:
	var pistol: WeaponStack = _weapon(&"item.pistol")
	assert_eq(pistol.jam_chance(), 0.0)
	pistol.wear(pistol.def.durability * 0.6)
	assert_eq(pistol.jam_chance(), 0.0)
	pistol.wear(pistol.def.durability * 0.3)
	assert_gt(pistol.jam_chance(), 0.0)
	assert_lt(pistol.jam_chance(), WeaponStack.tuning().number("wear.jam_chance"))


func test_repair_costs_less_for_less_wear_and_takes_all_or_nothing() -> void:
	var wrench: WeaponStack = _weapon(&"item.pipe_wrench")
	assert_true(wrench.repair_cost().is_empty())
	assert_false(wrench.repair(_inventory), "there is nothing to repair")
	wrench.wear(wrench.def.durability * 0.3)
	assert_eq(wrench.repair_cost()[&"item.scrap"], 1)
	wrench.wear(1000.0)
	assert_eq(wrench.repair_cost()[&"item.scrap"], 3)
	_inventory.give(ItemStack.create(&"item.scrap", 2))
	assert_false(wrench.repair(_inventory))
	assert_eq(_inventory.count_of(&"item.scrap"), 2, "nothing was taken")
	_inventory.give(ItemStack.create(&"item.scrap", 2))
	assert_true(wrench.repair(_inventory))
	assert_eq(_inventory.count_of(&"item.scrap"), 1)
	assert_eq(wrench.condition(), 1.0)
	assert_true(wrench.stack.can_merge(ItemStack.create(&"item.pipe_wrench")), "like new")


func test_two_mods_fit_and_come_off_again() -> void:
	var bat: WeaponStack = _weapon(&"item.baseball_bat")
	for id: StringName in [&"item.burn_wrap", &"item.serrated_edge", &"item.shock_coil"]:
		_inventory.give(ItemStack.create(id))
	assert_true(bat.fit(0, _mod(&"mod.burn_wrap"), _inventory))
	assert_eq(_inventory.count_of(&"item.burn_wrap"), 0)
	assert_false(bat.fit(1, _mod(&"mod.burn_wrap"), _inventory), "not the same one twice")
	assert_true(bat.fit(1, _mod(&"mod.serrated_edge"), _inventory))
	assert_true(bat.fit(0, _mod(&"mod.shock_coil"), _inventory), "it replaces the wrap")
	assert_eq(_inventory.count_of(&"item.burn_wrap"), 1)
	assert_true(bat.remove(1, _inventory))
	assert_false(bat.remove(1, _inventory))
	assert_eq(bat.mods(), [_mod(&"mod.shock_coil"), null] as Array[WeaponModDef])


func test_a_mod_is_not_lost_when_the_backpack_is_full() -> void:
	var bat: WeaponStack = _weapon(&"item.baseball_bat")
	_inventory.give(ItemStack.create(&"item.burn_wrap"))
	bat.fit(0, _mod(&"mod.burn_wrap"), _inventory)
	while _inventory.give(ItemStack.create(&"item.pipe_wrench")) == 0:
		pass
	assert_false(bat.remove(0, _inventory))
	assert_not_null(bat.mods()[0])


func test_mods_fit_only_their_kind_of_weapon() -> void:
	var pistol: WeaponStack = _weapon(&"item.pistol")
	assert_false(pistol.accepts(_mod(&"mod.serrated_edge")))
	assert_true(pistol.accepts(_mod(&"mod.uv_strip")))
	assert_false(pistol.accepts(null))


func test_mods_change_wear_and_damage() -> void:
	var bat: WeaponStack = _weapon(&"item.baseball_bat")
	_inventory.give(ItemStack.create(&"item.serrated_edge"))
	bat.fit(0, _mod(&"mod.serrated_edge"), _inventory)
	assert_almost_eq(bat.scale_of(&"damage_scale"), 1.1, 0.001)
	bat.wear(10.0)
	assert_almost_eq(bat.durability(), bat.def.durability - 11.5, 0.001)


func test_everything_survives_a_save() -> void:
	var pistol: WeaponStack = _weapon(&"item.pistol")
	_inventory.give(ItemStack.create(&"item.uv_strip"))
	pistol.fit(1, _mod(&"mod.uv_strip"), _inventory)
	pistol.set_loaded(5)
	pistol.wear(20.0)
	var text: String = JSON.stringify(pistol.stack.to_dict())
	var again: WeaponStack = WeaponStack.of(
		ItemStack.from_dict(JSON.parse_string(text) as Dictionary)
	)
	assert_eq(again.loaded(), 5)
	assert_eq(again.durability(), pistol.durability())
	assert_eq(again.mods(), pistol.mods())


func test_damage_falls_with_distance() -> void:
	var def: WeaponDef = Content.weapons.get_def(&"weapon.shotgun") as WeaponDef
	assert_eq(def.damage_at(def.near_m), def.damage)
	assert_almost_eq(def.damage_at(def.range_m), def.damage * def.far_damage, 0.001)


func test_every_weapon_item_has_a_definition_and_the_other_way_round() -> void:
	for def: ContentDef in Content.items.all():
		if (def as ItemDef).category == &"weapon":
			assert_not_null(_weapon(def.id), def.id)
	for def: ContentDef in Content.weapons.all():
		var item: StringName = StringName(String(def.id).replace("weapon.", "item."))
		assert_true(Content.items.has(item), item)
		for material: String in (def as WeaponDef).repair:
			assert_true(Content.items.has(StringName(material)), material)
		if (def as WeaponDef).is_gun():
			assert_true(Content.items.has((def as WeaponDef).ammo), def.id)
	for def: ContentDef in Content.registry(&"weapon_mods").all():
		assert_true(Content.items.has(WeaponModDef.item_of(def.id)), def.id)
