extends ScenarioTest
## The new weapons and mods in the hands of the real player.

var _inventory: InventoryComponent = null
var _melee: MeleeAttacker = null


func _open(item: StringName, mod: StringName = &"") -> void:
	await open_sandbox("player")
	_inventory = InventoryComponent.of(sandbox.player)
	_melee = MeleeAttacker.of(sandbox.player)
	_inventory.pick_up(ItemStack.create(item))
	if mod != &"":
		_inventory.give(ItemStack.create(WeaponModDef.item_of(mod)))
		var weapon: WeaponStack = WeaponHands.of(sandbox.player).weapon
		var def: WeaponModDef = Content.registry(&"weapon_mods").get_def(mod) as WeaponModDef
		assert_true(weapon.fit(0, def, _inventory))
		WeaponHands.of(sandbox.player).refresh()


## Stamina that one light attack takes.
func _cost_of_a_swing() -> float:
	var stamina: MeterComponent = MeterComponent.of(sandbox.player, MeterComponent.STAMINA)
	stamina.value = stamina.maximum
	_melee.attack_light()
	return stamina.maximum - stamina.value


func test_grip_tape_saves_stamina_and_a_weight_costs_it() -> void:
	await _open(&"item.crowbar")
	var plain: float = _cost_of_a_swing()
	await _open(&"item.crowbar", &"mod.grip_tape")
	assert_almost_eq(_cost_of_a_swing(), plain * 0.75, 0.05)
	await _open(&"item.crowbar", &"mod.weighted_head")
	assert_gt(_cost_of_a_swing(), plain)
	assert_almost_eq(_melee.moveset.damage_scale, 1.2, 0.001)


func test_taking_the_weapon_away_takes_its_mods_along() -> void:
	await _open(&"item.crowbar", &"mod.grip_tape")
	_inventory.select(_inventory.selected + 1)
	assert_true(_melee.moveset.extra.is_empty(), "fists have no tape")


func test_acid_goes_on_after_the_blow() -> void:
	await _open(&"item.machete", &"mod.caustic_edge")
	var dummy: Node2D = (
		(load("res://game/combat/training_dummy.tscn") as PackedScene).instantiate() as Node2D
	)
	dummy.position = sandbox.player.position + sandbox.player.transform.x * Units.m(1.0)
	sandbox.player.get_parent().add_child(dummy)
	var types: Array[StringName] = []
	HealthComponent.of(dummy).damaged.connect(
		func(info: DamageInfo) -> void: types.append(info.type)
	)
	await wait_physics_frames(3)
	_melee.attack_light()
	await seconds(0.8)
	assert_has(types, DamageInfo.SLASH)
	assert_has(types, DamageInfo.ACID)
