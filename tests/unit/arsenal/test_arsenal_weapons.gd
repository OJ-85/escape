extends GutTest
## The full set of melee weapons and mods: how many, how good, and what is new about them.

const TIERS: int = 4
const PER_TIER: int = 6
## Health of a husk, which a weapon of the middle tiers should kill with three light blows.
const HUSK: StringName = &"enemy.husk"

var _inventory: InventoryComponent = null


func before_each() -> void:
	Rng.seed_run(1)
	var owner_entity: Node2D = ComponentFixture.entity()
	_inventory = InventoryComponent.new()
	owner_entity.add_child(_inventory)
	add_child_autofree(owner_entity)


func _of_tier(tier: int) -> Array[WeaponDef]:
	var result: Array[WeaponDef] = []
	for def: ContentDef in Content.weapons.all():
		var weapon: WeaponDef = def as WeaponDef
		if not weapon.is_gun() and weapon.tier == tier:
			result.append(weapon)
	return result


func _moves(weapon: WeaponDef) -> MeleeMoveset:
	return CombatHands.moves_of(ItemStack.create(_item(weapon)))


func _item(weapon: WeaponDef) -> StringName:
	return StringName(String(weapon.id).replace("weapon.", "item."))


func _per_second(weapon: WeaponDef) -> float:
	var moves: MeleeMoveset = _moves(weapon)
	var seconds: float = 0.0
	for key: String in ["windup_seconds", "active_seconds", "recovery_seconds"]:
		seconds += moves.number(MeleeMoveset.LIGHT, key)
	return moves.number(MeleeMoveset.LIGHT, "damage") / seconds


func _fitted(item: StringName, mod: StringName) -> WeaponStack:
	var weapon: WeaponStack = WeaponStack.of(ItemStack.create(item))
	_inventory.give(ItemStack.create(WeaponModDef.item_of(mod)))
	var def: WeaponModDef = Content.registry(&"weapon_mods").get_def(mod) as WeaponModDef
	assert_true(weapon.fit(0, def, _inventory), "%s fits %s" % [mod, item])
	return weapon


func test_there_are_four_tiers_of_six_and_twelve_mods() -> void:
	for tier: int in range(1, TIERS + 1):
		assert_eq(_of_tier(tier).size(), PER_TIER, "tier %d" % tier)
	assert_eq(Content.registry(&"weapon_mods").size(), 12)


func test_a_better_tier_hits_harder_and_costs_more() -> void:
	var harm_before: float = 0.0
	var value_before: float = 0.0
	for tier: int in range(1, TIERS + 1):
		var harm: float = 0.0
		var value: float = 0.0
		for weapon: WeaponDef in _of_tier(tier):
			harm += _per_second(weapon) / PER_TIER
			value += (Content.items.get_def(_item(weapon)) as ItemDef).value / PER_TIER
		assert_gt(harm, harm_before * 1.05, "tier %d" % tier)
		assert_gt(value, value_before)
		harm_before = harm
		value_before = value


func test_a_husk_takes_two_to_five_light_blows() -> void:
	var health: float = (Content.enemies.get_def(HUSK) as EnemyDef).health
	for weapon: WeaponDef in _of_tier(1) + _of_tier(2) + _of_tier(3) + _of_tier(4):
		var blows: float = health / _moves(weapon).number(MeleeMoveset.LIGHT, "damage")
		assert_between(ceili(blows), 2, 5, String(weapon.id))
		if weapon.tier == 2:
			assert_between(ceili(blows), 3, 4, String(weapon.id))


func test_a_weapon_differs_from_the_moveset_it_is_like() -> void:
	var plain: MeleeMoveset = MeleeMoveset.tuned(&"sledge")
	var maul: MeleeMoveset = CombatHands.moves_of(ItemStack.create(&"item.rebar_maul"))
	assert_eq(maul.type, DamageInfo.BLUNT)
	assert_almost_eq(maul.number(&"heavy", "damage"), plain.number(&"heavy", "damage") * 1.23, 0.01)
	for key: String in ["windup_seconds", "recovery_seconds"]:
		assert_almost_eq(maul.number(&"light", key), plain.number(&"light", key) * 1.04, 0.001)
	assert_eq(maul.number(&"shove", "stamina"), plain.number(&"shove", "stamina"), "not the shove")
	assert_eq(MeleeMoveset.tuned(&"axe").number(&"light", "damage"), 32.0, "nothing is shared")


func test_every_weapon_is_like_a_moveset_that_exists() -> void:
	for def: ContentDef in Content.weapons.all():
		var moves: Dictionary = (def as WeaponDef).moves
		if not moves.is_empty():
			assert_true(CombatDamage.tuning().table("movesets").has(moves["like"]), def.id)


func test_an_extended_magazine_gives_back_what_no_longer_fits() -> void:
	var pistol: WeaponStack = _fitted(&"item.pistol", &"mod.extended_magazine")
	assert_eq(pistol.magazine(), roundi(pistol.def.magazine * 1.5))
	pistol.set_loaded(99)
	assert_eq(pistol.loaded(), pistol.magazine())
	var surplus: int = pistol.magazine() - pistol.def.magazine
	assert_true(pistol.remove(0, _inventory))
	assert_eq(pistol.loaded(), pistol.def.magazine)
	assert_eq(_inventory.count_of(&"item.pistol_rounds"), surplus)


func test_a_single_shot_takes_no_larger_magazine() -> void:
	var mod: WeaponModDef = (
		Content.registry(&"weapon_mods").get_def(&"mod.extended_magazine") as WeaponModDef
	)
	assert_false(WeaponStack.of(ItemStack.create(&"item.crossbow")).accepts(mod))
	assert_true(WeaponStack.of(ItemStack.create(&"item.shotgun")).accepts(mod))


func test_mods_for_guns_change_noise_and_spread() -> void:
	assert_lt(_fitted(&"item.pistol", &"mod.suppressor").scale_of(&"noise_scale"), 0.5)
	assert_lt(_fitted(&"item.rifle", &"mod.laser_sight").scale_of(&"spread_scale"), 1.0)


func test_a_reinforced_core_makes_a_weapon_last() -> void:
	var bat: WeaponStack = _fitted(&"item.nail_bat", &"mod.reinforced_core")
	bat.wear(bat.def.durability)
	assert_almost_eq(bat.condition(), 0.45, 0.001)
