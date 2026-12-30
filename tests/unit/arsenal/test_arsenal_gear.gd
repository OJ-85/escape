extends GutTest
## Worn gear, lamps and supplies on the real player, and how many of everything there are.

const TOOLS: Array[StringName] = [
	&"item.torch",
	&"item.lockpick",
	&"item.grapple_line",
	&"item.respirator",
	&"item.padded_jacket",
	&"item.riot_helmet",
	&"item.night_goggles",
	&"item.kevlar_vest",
	&"item.ghillie_cloak",
	&"item.handler_jacket",
	&"item.binoculars",
	&"item.lock_gun",
	&"item.multitool",
	&"item.headlamp",
	&"item.uv_torch",
]

var _player: PlayerController = null
var _inventory: InventoryComponent = null
var _health: HealthComponent = null
var _gear: ArsenalEffects = null


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(1)
	GameClock.set_time(1, 12.0)
	add_child_autofree(ProgressionSystem.new())
	_player = _spawn()


func after_each() -> void:
	Services.save.reset()
	GameClock.reset()


func _spawn() -> PlayerController:
	var player: PlayerController = (
		(load("res://game/player/player.tscn") as PackedScene).instantiate() as PlayerController
	)
	add_child_autofree(player)
	_inventory = InventoryComponent.of(player)
	_health = HealthComponent.of(player)
	_gear = ArsenalEffects.of(player)
	return player


func _item(id: String) -> ItemDef:
	return Content.items.get_def(StringName("item." + id)) as ItemDef


func _wear(id: String) -> void:
	_inventory.give(ItemStack.create(StringName("item." + id), 1))
	var index: int = -1
	for slot: int in _inventory.backpack.size():
		var stack: ItemStack = _inventory.backpack.at(slot)
		if stack != null and stack.item_id == StringName("item." + id):
			index = slot
	assert_true(_inventory.equip(_inventory.backpack, index), id)


func _use(id: String) -> bool:
	_inventory.give(ItemStack.create(StringName("item." + id), 1))
	for grid: ItemGrid in [_inventory.hotbar, _inventory.backpack]:
		for index: int in grid.size():
			var stack: ItemStack = grid.at(index)
			if stack != null and stack.item_id == StringName("item." + id):
				return _inventory.use(grid, index)
	return false


## What a hit takes, without the share that the difficulty takes off it.
func _hurt(amount: float) -> float:
	var taken: float = _health.apply_damage(DamageInfo.create(amount, DamageInfo.FIRE))
	return taken / RunMode.current().damage_taken()


func _effect(id: StringName) -> float:
	return SkillBody.of(_player).effect(id)


func test_the_counts_of_version_one() -> void:
	for id: StringName in TOOLS:
		assert_true(Content.items.has(id), id)
	assert_eq(TOOLS.size(), 15)
	var consumables: Array[ContentDef] = Content.items.all().filter(
		func(def: ContentDef) -> bool:
			return (def as ItemDef).category == &"consumable" and not def.has_tag(&"blueprint")
	)
	assert_gte(consumables.size(), 20)
	assert_gte(Content.registry(RecipeDef.KIND).size(), 70)


func test_everything_worn_does_something_that_exists() -> void:
	var known: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/perks/_schema/schema.json")
	)
	var names: Dictionary = known["properties"]["effects"]["properties"]
	for def: ContentDef in Content.items.all():
		var item: ItemDef = def as ItemDef
		for effect: String in item.worn_effects:
			assert_true(names.has(effect), "%s: %s" % [item.id, effect])
		for path: String in item.worn_tuning:
			# A wrong name raises an error, which fails the test.
			Content.tuning(StringName(path.get_slice(".", 0))).number(
				path.substr(path.find(".") + 1)
			)
	var buffs: Dictionary = ArsenalEffects.tuning().table("buffs")
	for buff: String in buffs:
		assert_true(Content.items.has(StringName("item." + buff)), buff)
		for effect: String in (buffs[buff] as Dictionary).get("effects", {}):
			assert_true(names.has(effect), "%s: %s" % [buff, effect])


func test_armour_takes_its_share_while_it_is_worn() -> void:
	assert_almost_eq(_hurt(10.0), 10.0, 0.01)
	_wear("padded_jacket")
	assert_almost_eq(_hurt(10.0), 9.2, 0.01)
	_wear("kevlar_vest")
	assert_almost_eq(_hurt(10.0), 7.5, 0.01, "in place of the jacket")
	assert_almost_eq(_effect(&"stamina_cost"), 1.12, 0.001)
	_wear("riot_helmet")
	assert_almost_eq(_hurt(10.0), 7.5 * 0.9, 0.01, "on top of the vest")
	assert_gt(CombatBody.of(_player).overrides["poise"], 60.0)
	for slot: int in _inventory.equipment.size():
		_inventory.stow(_inventory.equipment, slot)
	assert_almost_eq(_hurt(10.0), 10.0, 0.01)


func test_a_cloak_hides_and_goggles_see() -> void:
	_wear("ghillie_cloak")
	assert_almost_eq(_effect(&"visibility"), 0.75, 0.001)
	assert_almost_eq(NoiseEmitter.of(_player).radius_scale, 0.9, 0.001)
	_wear("night_goggles")
	assert_almost_eq(ViralLoad.of(_player).effect(&"night_vision"), 0.6, 0.001)


func test_the_handler_jacket_against_bites() -> void:
	_wear("handler_jacket")
	ViralLoad.of(_player).add(10.0)
	assert_almost_eq(ViralLoad.of(_player).amount(), 6.0, 0.01)


func test_tools_change_numbers_and_give_them_back() -> void:
	var zone: float = Content.tuning(&"loot").number("lock.zone")
	var sight: float = Content.tuning(&"senses").number("sight.range_m")
	_wear("lock_gun")
	assert_almost_eq(Content.tuning(&"loot").number("lock.zone"), zone * 1.3, 0.001)
	_wear("binoculars")
	assert_almost_eq(Content.tuning(&"loot").number("lock.zone"), zone, 0.001, "one tool only")
	assert_almost_eq(Content.tuning(&"senses").number("sight.range_m"), sight * 1.2, 0.001)
	_wear("multitool")
	assert_almost_eq(Content.tuning(&"weapons").number("wear.per_use"), 0.8, 0.001)
	_player.get_parent().remove_child(_player)
	assert_almost_eq(Content.tuning(&"weapons").number("wear.per_use"), 1.0, 0.001)
	add_child(_player)


func test_lamps_change_the_torch() -> void:
	var torch: TorchLight = TorchLight.of(_player)
	var cone: float = torch.cone_degrees
	var exposure: float = torch.carrier_exposure
	_wear("headlamp")
	assert_almost_eq(torch.cone_degrees, cone * 1.6, 0.01)
	assert_lt(torch.carrier_exposure, exposure)
	assert_eq(torch.uv, 0.0)
	_wear("uv_torch")
	assert_lt(torch.cone_degrees, cone)
	assert_gt(torch.uv, 0.0)
	_wear("torch")
	assert_almost_eq(torch.cone_degrees, cone, 0.01)
	assert_eq(torch.uv, 0.0)
	assert_eq(torch.color, TorchLight.COLOUR)


func test_the_ultraviolet_torch_runs_out_and_recovers() -> void:
	var torch: TorchLight = TorchLight.of(_player)
	assert_eq(_gear.charge(), -1.0, "nothing worn")
	_wear("uv_torch")
	torch.switch(true)
	var seconds: float = _item("uv_torch").lamp["seconds"]
	_gear._physics_process(seconds / 2.0)
	assert_almost_eq(_gear.charge(), 0.5, 0.01)
	assert_true(torch.enabled)
	_gear._physics_process(seconds)
	assert_false(torch.enabled)
	_gear._physics_process(5.0)
	assert_gt(_gear.charge(), 0.1)


func test_there_is_no_light_without_something_that_gives_it() -> void:
	var torch: TorchLight = TorchLight.of(_player)
	assert_false(torch.available)
	torch.switch(true)
	assert_false(torch.enabled)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	inventory.give(ItemStack.create(&"item.torch"))
	assert_true(torch.available)
	torch.switch(true)
	assert_true(torch.enabled)
	assert_eq(inventory.worn(&"light").item_id, &"item.torch", "it is put on as well")
	inventory.equipment.clear()
	assert_false(torch.enabled, "gone with the torch")


func test_a_torch_uses_up_batteries() -> void:
	var torch: TorchLight = TorchLight.of(_player)
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	_wear("torch")
	inventory.give(ItemStack.create(&"item.battery"))
	torch.switch(true)
	var seconds: float = _item("torch").lamp["seconds"]
	_gear._physics_process(seconds / 2.0)
	assert_almost_eq(_gear.charge(), 0.5, 0.01)
	torch.switch(false)
	_gear._physics_process(seconds)
	assert_almost_eq(_gear.charge(), 0.5, 0.01, "it does not fill up by itself")
	torch.switch(true)
	_gear._physics_process(seconds)
	assert_true(torch.enabled, "a new battery went in")
	assert_eq(inventory.count_of(&"item.battery"), 0)
	_gear._physics_process(seconds + 1.0)
	assert_false(torch.enabled)
	torch.switch(true)
	assert_false(torch.enabled, "empty, and no other battery")
	inventory.give(ItemStack.create(&"item.battery"))
	torch.switch(true)
	assert_true(torch.enabled)


func test_a_run_from_before_lights_had_to_be_found_gets_a_torch() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	_gear.load_state({"buffs": {}, "charge": 1.0})
	_gear._physics_process(0.1)
	assert_eq(inventory.worn(&"light").item_id, &"item.torch")
	inventory.equipment.clear()
	_gear.load_state(_gear.save_state())
	_gear._physics_process(0.1)
	assert_null(inventory.worn(&"light"), "a new run has to find one")


func test_an_injection_works_for_a_while_and_is_not_wasted() -> void:
	watch_signals(Events.ui)
	var stamina: MeterComponent = MeterComponent.of(_player, MeterComponent.STAMINA)
	stamina.value = 0.0
	assert_true(_use("adrenaline_shot"))
	assert_eq(stamina.value, stamina.maximum)
	assert_almost_eq(_effect(&"speed"), 1.15, 0.001)
	assert_almost_eq(_hurt(10.0), 8.5, 0.01)
	assert_false(_use("adrenaline_shot"), "it still works")
	_gear._physics_process(21.0)
	assert_eq(_effect(&"speed"), 1.0)
	assert_signal_emitted(Events.ui, "toast_requested")


func test_what_the_other_supplies_do() -> void:
	var wounds: CombatWounds = CombatWounds.of(_player)
	wounds.inflict(CombatWounds.BLEEDING)
	assert_true(_use("clotting_powder"))
	assert_false(wounds.has(CombatWounds.BLEEDING))
	assert_almost_eq(wounds.chance_scale, 0.2, 0.001)
	assert_true(_use("caffeine_pills"))
	assert_almost_eq(_effect(&"stamina_regen"), 1.4, 0.001)
	assert_true(_use("bloom_extract"))
	var viral: ViralLoad = ViralLoad.of(_player)
	assert_almost_eq(viral.effect(&"sense_m"), 14.0, 0.001)
	assert_almost_eq(viral.amount(), 6.0, 0.01)
	assert_true(_use("prophylactic"))
	viral.add(10.0)
	assert_almost_eq(viral.amount(), 10.0, 0.01)
	var settle: float = Content.tuning(&"weapons").number("aim.settle_seconds")
	assert_true(_use("moonshine"))
	assert_gt(Content.tuning(&"weapons").number("aim.settle_seconds"), settle)
	assert_almost_eq(_hurt(10.0), 8.5, 0.01)


func test_a_trauma_kit_mends_everything_and_jerky_a_little() -> void:
	_health.health = 10.0
	CombatWounds.of(_player).inflict(CombatWounds.FRACTURE)
	assert_true(_use("jerky"))
	assert_almost_eq(_health.health, 28.0, 0.01)
	assert_true(_use("trauma_kit"))
	assert_eq(_health.health, _health.max_health)
	assert_false(CombatWounds.of(_player).has(CombatWounds.FRACTURE))


func test_a_save_keeps_the_seconds_and_the_gear() -> void:
	_wear("kevlar_vest")
	_gear.start(&"prophylactic", 100.0)
	assert_true(Services.save.save_game(&"arsenal"))
	_gear.load_state({"buffs": {}, "charge": 1.0})
	assert_eq(_effect(&"viral_gain"), 1.0)
	assert_true(Services.save.load_game(&"arsenal"))
	assert_almost_eq(_gear.seconds_left(&"prophylactic"), 100.0, 0.01)
	assert_almost_eq(_effect(&"viral_gain"), 0.4, 0.001)
	assert_almost_eq(_effect(&"damage_taken"), 0.75, 0.001)


func test_all_of_it_can_be_found_or_made() -> void:
	var made: Array = Content.registry(RecipeDef.KIND).all().map(
		func(def: ContentDef) -> StringName: return (def as RecipeDef).item
	)
	var out_of_reach: Array[StringName] = []
	for id: StringName in LootTable.items_not_found():
		var item: ItemDef = Content.items.get_def(id) as ItemDef
		if item.name_key.begins_with("arsenal.") and id not in made:
			out_of_reach.append(id)
	assert_eq(out_of_reach, [] as Array[StringName])
