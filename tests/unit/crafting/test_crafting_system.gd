extends GutTest
## Paying, tiers, blueprints and saving.

var _player: Node2D = null
var _inventory: InventoryComponent = null
var _system: CraftingSystem = null


func before_each() -> void:
	Services.save.reset()
	_player = ComponentFixture.entity()
	_player.add_to_group(Groups.PLAYER)
	_inventory = InventoryComponent.new()
	_player.add_child(_inventory)
	add_child_autofree(_player)
	_system = CraftingSystem.new()
	add_child_autofree(_system)


func after_each() -> void:
	Services.save.reset()


func _give(id: StringName, count: int) -> void:
	assert_eq(_inventory.give(ItemStack.create(id, count)), 0)


func _give_costs(costs: Dictionary[StringName, int]) -> void:
	for id: StringName in costs:
		_give(id, costs[id])


func _bench(tier: int = 1) -> CraftingStation:
	var bench: CraftingStation = _system.station_of(&"test.bench", CraftingStation.WORKBENCH)
	bench.tier = tier
	return bench


func test_a_bandage_by_hand_from_cloth_to_backpack() -> void:
	watch_signals(Events.items)
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.bandage")
	assert_eq(_system.problem(_system.hands(), recipe, _inventory), &"crafting.problem.materials")
	assert_false(_system.start(_system.hands(), recipe, _inventory))
	_give(&"item.cloth", 3)
	assert_true(_system.start(_system.hands(), recipe, _inventory))
	assert_eq(_inventory.count_of(&"item.cloth"), 1, "paid at once")
	_system.advance(recipe.minutes)
	assert_eq(_inventory.count_of(&"item.bandage"), 1)
	assert_signal_emit_count(Events.items, "crafted", 1)


func test_a_workbench_of_too_low_a_tier_refuses() -> void:
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.fire_axe")
	_give_costs(recipe.costs())
	assert_eq(_system.problem(_bench(1), recipe, _inventory), &"crafting.problem.tier")
	assert_false(_system.start(_bench(1), recipe, _inventory))
	assert_eq(_inventory.count_of(&"item.wood"), recipe.costs()[&"item.wood"], "nothing is lost")
	assert_true(_system.start(_bench(2), recipe, _inventory))


func test_upgrades_cost_materials_and_only_work_at_home() -> void:
	var bench: CraftingStation = _bench(1)
	_give_costs(bench.upgrade_cost())
	assert_false(_system.upgrade(bench, _inventory), "not a hideout")
	bench.hideout_id = &"hideout.test"
	assert_true(_system.upgrade(bench, _inventory))
	assert_eq(bench.tier, 2)
	assert_eq(_inventory.count_of(&"item.wood"), 0)
	assert_false(_system.upgrade(bench, _inventory), "the next one is not paid")


func test_a_blueprint_is_read_once_and_teaches_all_its_recipes() -> void:
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.crossbow")
	assert_does_not_have(_system.recipes_for(_bench(4)), recipe)
	assert_eq(_system.problem(_bench(4), recipe, _inventory), &"crafting.problem.unknown")
	_give(recipe.blueprint, 2)
	assert_true(_inventory.use(_inventory.backpack, 0))
	assert_has(_system.recipes_for(_bench(4)), recipe)
	assert_has(_system.recipes_for(_bench(4)), RecipeDef.by_id(&"recipe.bolts"))
	assert_false(_inventory.use(_inventory.backpack, 1), "the second copy is kept")
	assert_eq(_inventory.count_of(recipe.blueprint), 1)


func test_the_queue_has_an_end_and_cancelling_gives_everything_back() -> void:
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.bandage")
	var length: int = Content.tuning(&"crafting").integer("queue_length")
	_give(&"item.cloth", 2 * (length + 1))
	for index: int in length:
		assert_true(_system.start(_system.hands(), recipe, _inventory))
	assert_eq(_system.problem(_system.hands(), recipe, _inventory), &"crafting.problem.queue")
	_system.advance(1.0)
	_system.cancel(_system.hands(), 0, _inventory)
	assert_eq(_inventory.count_of(&"item.cloth"), 4)
	assert_eq(_system.hands().jobs.size(), length - 1)


func test_a_fight_interrupts_work_by_hand_but_bleeding_does_not() -> void:
	_give(&"item.cloth", 2)
	_system.start(_system.hands(), RecipeDef.by_id(&"recipe.bandage"), _inventory)
	Events.combat.entity_damaged.emit(_player, DamageInfo.create(1.0, CombatDamage.BLEED))
	assert_eq(_system.hands().pause_minutes, 0.0)
	Events.combat.entity_damaged.emit(_player, DamageInfo.create(1.0, DamageInfo.BITE))
	assert_gt(_system.hands().pause_minutes, 0.0)
	_system.hands().pause_minutes = 0.0
	Events.combat.attack_started.emit(_player, &"light")
	assert_gt(_system.hands().pause_minutes, 0.0)


func test_a_save_restores_benches_and_blueprints_into_the_same_objects() -> void:
	var bench: CraftingStation = _bench(2)
	_system.learn(&"item.blueprint_crossbow")
	_give(&"item.cloth", 2)
	_system.start(bench, RecipeDef.by_id(&"recipe.bandage"), _inventory)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_system.save_state()))
	_system.advance(100.0)
	_system.upgrade(bench, _inventory)
	_system.learn(&"item.blueprint_electrics")
	var later: CraftingStation = _system.station_of(&"test.later", CraftingStation.WORKBENCH)
	later.tier = 4
	_system.load_state(saved)
	assert_eq(bench.jobs.size(), 1)
	assert_eq(bench.tier, 2)
	assert_true(bench.tray.is_empty())
	assert_eq(later.tier, 1, "it did not exist yet")
	assert_true(_system.has_read(&"item.blueprint_crossbow"))
	assert_false(_system.has_read(&"item.blueprint_electrics"))


func test_work_is_paid_from_the_stash_within_reach_after_the_backpack() -> void:
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.bandage")
	var stash: ItemGrid = ItemGrid.new(4, 1)
	stash.add(ItemStack.create(&"item.cloth", 5))
	_give(&"item.cloth", 1)
	assert_eq(_system.problem(_system.hands(), recipe, _inventory), &"crafting.problem.materials")
	_inventory.reach = stash
	assert_eq(_inventory.at_hand(&"item.cloth"), 6)
	assert_true(_system.start(_system.hands(), recipe, _inventory))
	assert_eq(_inventory.count_of(&"item.cloth"), 0, "what is carried goes first")
	assert_eq(stash.count_of(&"item.cloth"), 4)
