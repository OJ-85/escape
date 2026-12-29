class_name TradeDesk
extends Node
## Knows what every trader has, brings new deliveries and says who will trade. A world system,
## saved as the section `trade`. See docs/features/trade.md.

const GROUP: StringName = &"trade_desk"

## Trader ID to the stock they have now. Only of those whom the player has dealt with.
var _stocks: Dictionary[StringName, ItemGrid] = {}
## The delivery that each stock came with.
var _deliveries: Dictionary[StringName, int] = {}


static func current(tree: SceneTree) -> TradeDesk:
	return tree.get_first_node_in_group(GROUP) as TradeDesk


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(&"trade", save_state, load_state)


## What a trader has now. A new delivery replaces everything, also what the player sold.
func stock_of(trader_id: StringName) -> ItemGrid:
	var trader: TraderDef = TraderDef.find(trader_id)
	var delivery: int = floori(GameClock.total_minutes() / trader.minutes_between_deliveries())
	if not _stocks.has(trader_id) or _deliveries[trader_id] != delivery:
		_deliveries[trader_id] = delivery
		_stocks[trader_id] = _deliver(trader, delivery)
	return _stocks[trader_id]


## In-game hours until the next delivery.
func hours_to_delivery(trader_id: StringName) -> float:
	var minutes: float = TraderDef.find(trader_id).minutes_between_deliveries()
	return (minutes - fmod(GameClock.total_minutes(), minutes)) / 60.0


## The text key of why somebody will not trade, or empty when they will.
func refusal(trader_id: StringName, player: Node) -> StringName:
	var trader: TraderDef = TraderDef.find(trader_id)
	var people: NpcSystem = NpcSystem.current(get_tree())
	if people != null and not people.is_alive(trader.npc):
		return &"trade.refuse.gone"
	var factions: Factions = Factions.current(get_tree())
	if factions != null and trader.faction() != &"" and factions.is_hostile(trader.faction()):
		return &"trade.refuse.hostile"
	var viral: ViralLoad = ViralLoad.of(player)
	if viral != null and viral.is_trade_refused():
		return &"trade.refuse.infected"
	return &""


## Starts a deal at today's prices. Null when they refuse.
func begin(trader_id: StringName, player: Node) -> TradeDeal:
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if inventory == null or refusal(trader_id, player) != &"":
		return null
	var trader: TraderDef = TraderDef.find(trader_id)
	return TradeDeal.create(trader, stock_of(trader_id), inventory, _price_factor(trader, player))


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for id: StringName in _stocks:
		state[String(id)] = {"delivery": _deliveries[id], "stock": _stocks[id].save_state()}
	return state


func load_state(state: Dictionary) -> void:
	_stocks.clear()
	_deliveries.clear()
	for id: String in state:
		if not Content.registry(TraderDef.KIND).has(StringName(id)):
			continue
		var data: Dictionary = state[id]
		var grid: ItemGrid = _empty_stock()
		grid.load_state(data["stock"] as Dictionary)
		_stocks[StringName(id)] = grid
		_deliveries[StringName(id)] = int(data["delivery"] as float)


## What their faction thinks of the player, and how infected the player looks.
func _price_factor(trader: TraderDef, player: Node) -> float:
	var result: float = 1.0
	var factions: Factions = Factions.current(get_tree())
	if factions != null and trader.faction() != &"":
		result *= factions.price_factor(trader.faction())
	var viral: ViralLoad = ViralLoad.of(player)
	if viral != null:
		result *= viral.price_factor()
	return result


## Drawn like loot, so the same run always brings the same goods.
func _deliver(trader: TraderDef, delivery: int) -> ItemGrid:
	var table: LootTable = LootTable.new()
	table.id = trader.id
	table.rolls = trader.stock
	var for_friends: Dictionary[StringName, StringName] = {}
	for entry: Dictionary in trader.stock:
		if entry.has("standing"):
			for_friends[StringName(entry["item"] as String)] = StringName(
				entry["standing"] as String
			)
	var factions: Factions = Factions.current(get_tree())
	var grid: ItemGrid = _empty_stock()
	for stack: ItemStack in table.roll(StringName("%s/%d" % [trader.id, delivery])):
		if for_friends.has(stack.item_id):
			var wanted: StringName = for_friends[stack.item_id]
			if factions == null or trader.faction() == &"":
				continue
			if not factions.is_at_least(trader.faction(), wanted):
				continue
		grid.add(stack)
	return grid


func _empty_stock() -> ItemGrid:
	var tuning: TuningTable = Content.tuning(&"trade")
	return ItemGrid.new(tuning.integer("stock.columns"), tuning.integer("stock.rows"))
