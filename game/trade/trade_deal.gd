class_name TradeDeal
extends RefCounted
## What the player and a trader have put on the table. Nothing moves until `close` succeeds, so
## a deal that is dropped or interrupted cannot lose anything.

signal changed

const NOTHING: StringName = &"trade.problem.nothing"
const TOO_LITTLE: StringName = &"trade.problem.too_little"
const NO_ROOM: StringName = &"trade.problem.no_room"

var trader: TraderDef = null
var stock: ItemGrid = null
var inventory: InventoryComponent = null
var price_factor: float = 1.0

## How many of the stack in each slot are on the table: grid to slot to count.
var _chosen: Dictionary[ItemGrid, Dictionary] = {}


static func create(
	with: TraderDef, their_stock: ItemGrid, player_inventory: InventoryComponent, factor: float
) -> TradeDeal:
	var deal: TradeDeal = TradeDeal.new()
	deal.trader = with
	deal.stock = their_stock
	deal.inventory = player_inventory
	deal.price_factor = factor
	deal.clear()
	return deal


## What the player can offer from. What is worn has to be taken off first.
func own_grids() -> Array[ItemGrid]:
	return [inventory.hotbar, inventory.backpack]


func clear() -> void:
	_chosen = {stock: {}, inventory.hotbar: {}, inventory.backpack: {}}
	changed.emit()


func chosen(grid: ItemGrid, index: int) -> int:
	return _chosen[grid].get(index, 0) as int


## Points for one of the stack in a slot. Zero when the trader does not take it.
func price(grid: ItemGrid, index: int) -> int:
	var stack: ItemStack = grid.at(index)
	if stack == null:
		return 0
	if grid == stock:
		return TradePrices.ask(stack, price_factor)
	return TradePrices.bid(trader, stack, price_factor)


## Puts more of a stack on the table, or takes some back with a negative count. Returns how
## many really moved.
func add(grid: ItemGrid, index: int, count: int) -> int:
	var stack: ItemStack = grid.at(index)
	if stack == null or price(grid, index) == 0:
		return 0
	var before: int = chosen(grid, index)
	var now: int = clampi(before + count, 0, stack.count)
	if now == before:
		return 0
	if now > 0:
		_chosen[grid][index] = now
	else:
		_chosen[grid].erase(index)
	changed.emit()
	return now - before


## What the trader asks for everything the player wants.
func asked() -> int:
	return _total(stock)


## What the player's side is worth to the trader.
func offered() -> int:
	return _total(inventory.hotbar) + _total(inventory.backpack)


## The text key of what stands in the way, or empty.
func problem() -> StringName:
	if asked() == 0:
		return NOTHING
	if offered() < asked():
		return TOO_LITTLE
	return &"" if _fits() else NO_ROOM


## Swaps both sides. All or nothing.
func close() -> bool:
	if problem() != &"":
		return false
	var wanted: Array[ItemStack] = _take(stock)
	var given: Array[ItemStack] = _take(inventory.hotbar) + _take(inventory.backpack)
	for stack: ItemStack in wanted:
		inventory.give(stack)
	for stack: ItemStack in given:
		_put_in_stock(stack)
	clear()
	return true


func _total(grid: ItemGrid) -> int:
	var total: int = 0
	for index: int in _chosen[grid]:
		total += price(grid, index) * chosen(grid, index)
	return total


func _take(grid: ItemGrid) -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	for index: int in _chosen[grid]:
		result.append(grid.take(index, chosen(grid, index)))
	return result


## A trader always finds a place for something.
func _put_in_stock(stack: ItemStack) -> void:
	while stock.room_for(stack) < stack.count:
		stock.resize(stock.columns, ceili(float(stock.size()) / stock.columns) + 1)
	stock.add(stack)


## Tries the swap on copies, in the way InventoryComponent.give does it.
func _fits() -> bool:
	var hotbar: ItemGrid = _copy_without_chosen(inventory.hotbar)
	var backpack: ItemGrid = _copy_without_chosen(inventory.backpack)
	for index: int in _chosen[stock]:
		var stack: ItemStack = stock.at(index)
		var coming: ItemStack = ItemStack.create(stack.item_id, chosen(stock, index), stack.state)
		coming.count = hotbar.add(coming, true)
		if coming.count > 0 and backpack.add(coming) > 0:
			return false
	return true


func _copy_without_chosen(grid: ItemGrid) -> ItemGrid:
	var copy: ItemGrid = ItemGrid.new(grid.columns, 1)
	copy.load_state(grid.save_state())
	for index: int in _chosen[grid]:
		copy.take(index, chosen(grid, index))
	return copy
