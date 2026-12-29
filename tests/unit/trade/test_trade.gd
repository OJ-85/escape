extends GutTest
## Prices, deals and deliveries, without a screen.

const HOLLIS: StringName = &"trader.samples.hollis"
const FERRYMEN: StringName = &"faction.ferrymen"

var _root: Node = null
var _inventory: InventoryComponent = null
var _viral: MeterComponent = null
var _desk: TradeDesk = null
var _factions: Factions = null


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(3)
	GameClock.reset()
	GameClock.set_time(1, 12.0)
	_root = Node2D.new()
	_root.add_to_group(Groups.ENTITY)
	_inventory = InventoryComponent.new()
	_viral = MeterComponent.new()
	_viral.id = &"viral_load"
	_viral.maximum = 100.0
	_viral.value = 0.0
	_root.add_child(_inventory)
	_root.add_child(_viral)
	add_child_autofree(_root)
	_factions = Factions.new()
	add_child_autofree(_factions)
	_desk = TradeDesk.new()
	add_child_autofree(_desk)


func after_each() -> void:
	Services.save.reset()
	GameClock.reset()


func _slot(grid: ItemGrid, id: StringName) -> int:
	for index: int in grid.size():
		if grid.at(index) != null and grid.at(index).item_id == id:
			return index
	return -1


func _listing(grid: ItemGrid) -> String:
	return JSON.stringify(grid.save_state())


func _stack(id: StringName, state: Dictionary = {}) -> ItemStack:
	return ItemStack.create(id, 1, state)


# --- Prices


func test_a_better_standing_lowers_what_the_player_pays() -> void:
	var asks: Array[int] = []
	for value: int in [-40, 0, 40, 90]:
		_factions.change(FERRYMEN, value - _factions.reputation(FERRYMEN))
		var factor: float = _factions.price_factor(FERRYMEN)
		asks.append(TradePrices.ask(_stack(&"item.bandage"), factor))
	for index: int in range(1, asks.size()):
		assert_lt(asks[index], asks[index - 1])


func test_wear_mods_and_rounds_change_the_worth() -> void:
	var good: float = TradePrices.worth(_stack(&"item.pistol"))
	assert_lt(TradePrices.worth(_stack(&"item.pistol", {"durability": 30.0})), good)
	assert_gt(TradePrices.worth(_stack(&"item.pistol", {"durability": 0.0})), 0.0)
	assert_gt(TradePrices.worth(_stack(&"item.pistol", {"loaded": 5})), good)
	assert_gt(TradePrices.worth(_stack(&"item.pistol", {"mods": ["mod.uv_strip", ""]})), good)


func test_a_trader_has_tastes() -> void:
	var hollis: TraderDef = TraderDef.find(HOLLIS)
	assert_eq(TradePrices.bid(hollis, _stack(&"item.bottle"), 1.0), 0)
	assert_eq(TradePrices.bid(hollis, _stack(&"item.shop_key"), 1.0), 0, "keys are not for sale")
	var food: float = hollis.interest_in(Content.items.get_def(&"item.canned_food") as ItemDef)
	assert_eq(food, 1.3)


## Otherwise the player could walk in circles and get rich.
func test_nothing_can_be_bought_and_sold_at_a_profit() -> void:
	var cheapest: float = Content.tuning(&"factions").number("price_factor.allied")
	for item: ContentDef in Content.items.all():
		var stack: ItemStack = _stack(item.id)
		var lowest_ask: int = TradePrices.ask(stack, cheapest)
		var highest_bid: int = 0
		for def: ContentDef in Content.registry(TraderDef.KIND).all():
			var trader: TraderDef = def as TraderDef
			highest_bid = maxi(highest_bid, TradePrices.bid(trader, stack, cheapest))
		assert_lte(highest_bid, lowest_ask, item.id)


# --- Deals


func test_a_deal_moves_both_sides_or_nothing() -> void:
	_inventory.give(ItemStack.create(&"item.canned_food", 5))
	var deal: TradeDeal = _desk.begin(HOLLIS, _root)
	var food: int = _slot(_inventory.backpack, &"item.canned_food")
	var bandage: int = _slot(deal.stock, &"item.bandage")
	var bandages: int = deal.stock.count_of(&"item.bandage")
	assert_eq(deal.problem(), TradeDeal.NOTHING)
	assert_eq(deal.add(deal.stock, bandage, 1), 1)
	assert_eq(deal.problem(), TradeDeal.TOO_LITTLE)
	assert_false(deal.close())
	assert_eq(_inventory.count_of(&"item.canned_food"), 5, "nothing moved")

	while deal.problem() == TradeDeal.TOO_LITTLE:
		assert_eq(deal.add(_inventory.backpack, food, 1), 1)
	var paid: int = deal.chosen(_inventory.backpack, food)
	assert_gte(deal.offered(), deal.asked())
	assert_true(deal.close())
	assert_eq(_inventory.count_of(&"item.bandage"), 1)
	assert_eq(_inventory.count_of(&"item.canned_food"), 5 - paid)
	assert_eq(deal.stock.count_of(&"item.bandage"), bandages - 1)
	assert_eq(deal.stock.count_of(&"item.canned_food"), paid)
	assert_eq(deal.asked() + deal.offered(), 0, "the table is empty again")


func test_only_what_is_there_goes_on_the_table() -> void:
	_inventory.give(ItemStack.create(&"item.scrap", 3))
	_inventory.give(ItemStack.create(&"item.shop_key", 1))
	var deal: TradeDeal = _desk.begin(HOLLIS, _root)
	var scrap: int = _slot(_inventory.backpack, &"item.scrap")
	assert_eq(deal.add(_inventory.backpack, scrap, 10), 3)
	assert_eq(deal.add(_inventory.backpack, scrap, -1), -1)
	assert_eq(deal.add(_inventory.backpack, scrap, -10), -2)
	var key: int = _slot(_inventory.backpack, &"item.shop_key")
	assert_eq(deal.add(_inventory.backpack, key, 1), 0)


func test_a_full_backpack_needs_room() -> void:
	for _index: int in _inventory.backpack.size():
		_inventory.backpack.add(_stack(&"item.fire_axe"))
	var deal: TradeDeal = _desk.begin(HOLLIS, _root)
	_inventory.hotbar.add(_stack(&"item.rifle"))
	deal.add(_inventory.hotbar, 0, 1)
	deal.add(deal.stock, _slot(deal.stock, &"item.bandage"), 1)
	assert_eq(deal.problem(), TradeDeal.NO_ROOM, "bandages go to the backpack")
	deal.add(_inventory.backpack, 0, 1)
	assert_eq(deal.problem(), &"", "the axe makes room")
	assert_true(deal.close())


func test_a_trader_takes_more_than_the_shelves_hold() -> void:
	var deal: TradeDeal = _desk.begin(HOLLIS, _root)
	while deal.stock.first_empty() >= 0:
		deal.stock.add(_stack(&"item.fire_axe"))
	_inventory.backpack.add(_stack(&"item.rifle"))
	deal.add(_inventory.backpack, 0, 1)
	deal.add(deal.stock, _slot(deal.stock, &"item.bandage"), 1)
	assert_true(deal.close())
	assert_eq(deal.stock.count_of(&"item.rifle"), 1)


# --- Stock


func test_the_same_run_brings_the_same_goods() -> void:
	var first: String = _listing(_desk.stock_of(HOLLIS))
	_desk.load_state({})
	assert_eq(_listing(_desk.stock_of(HOLLIS)), first)
	Rng.seed_run(4)
	_desk.load_state({})
	assert_ne(_listing(_desk.stock_of(HOLLIS)), first)


func test_a_delivery_replaces_the_stock() -> void:
	var grid: ItemGrid = _desk.stock_of(HOLLIS)
	grid.clear()
	GameClock.advance((_desk.hours_to_delivery(HOLLIS) - 0.5) * 60.0)
	assert_true(_desk.stock_of(HOLLIS).is_empty(), "sold out until then")
	GameClock.advance(60.0)
	assert_gt(_desk.stock_of(HOLLIS).count_of(&"item.bandage"), 0)


func test_friends_are_offered_more() -> void:
	var seen: Dictionary[bool, int] = {true: 0, false: 0}
	for is_friend: bool in [false, true]:
		_factions.change(FERRYMEN, 100 if is_friend else 0)
		for run: int in 20:
			Rng.seed_run(run + 1)
			_desk.load_state({})
			seen[is_friend] += _desk.stock_of(HOLLIS).count_of(&"item.shotgun")
	assert_eq(seen[false], 0)
	assert_gt(seen[true], 0)


func test_some_players_are_turned_away() -> void:
	assert_eq(_desk.refusal(HOLLIS, _root), &"")
	_viral.value = 80.0
	assert_eq(_desk.refusal(HOLLIS, _root), &"trade.refuse.infected")
	assert_null(_desk.begin(HOLLIS, _root))
	_viral.value = 0.0
	_factions.change(FERRYMEN, -200)
	assert_eq(_desk.refusal(HOLLIS, _root), &"trade.refuse.hostile")


func test_a_trade_survives_saving_and_loading() -> void:
	Services.save.register_section(&"pack", _inventory.save_state, _inventory.load_state)
	_inventory.give(ItemStack.create(&"item.rifle", 1, {"durability": 40.0, "loaded": 2}))
	var deal: TradeDeal = _desk.begin(HOLLIS, _root)
	deal.add(_inventory.backpack, 0, 1)
	deal.add(deal.stock, _slot(deal.stock, &"item.bandage"), 1)
	assert_true(deal.close())
	var theirs: String = _listing(_desk.stock_of(HOLLIS))
	var ours: String = _listing(_inventory.backpack)
	assert_true(Services.save.save_game(&"test"))
	_desk.stock_of(HOLLIS).clear()
	_inventory.backpack.clear()
	assert_true(Services.save.load_game(&"test"))
	var stock: ItemGrid = _desk.stock_of(HOLLIS)
	assert_eq(_inventory.count_of(&"item.bandage"), 1)
	assert_eq(JSON.parse_string(_listing(stock)), JSON.parse_string(theirs))
	assert_eq(JSON.parse_string(_listing(_inventory.backpack)), JSON.parse_string(ours))
	var rifle: ItemStack = stock.at(_slot(stock, &"item.rifle"))
	assert_almost_eq(WeaponStack.of(rifle).condition(), 0.5, 0.001)
	assert_eq(WeaponStack.of(rifle).loaded(), 2)
