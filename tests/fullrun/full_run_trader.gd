class_name FullRunTrader
extends RefCounted
## Barters for what the route needs, with the trader of a region.

const TRADERS: Dictionary[StringName, StringName] = {
	&"region.brennock": &"trader.brennock.novak",
	&"region.stacks": &"trader.stacks.mercer",
	&"region.coldwater": &"trader.coldwater.wick",
	&"region.buffer": &"trader.buffer.doyle"
}
## What the player says to see the goods.
const OPENERS: Dictionary[StringName, String] = {
	&"region.brennock": "brennock.novak.trade",
	&"region.stacks": "stacks.mercer.show",
	&"region.coldwater": "coldwater.wick.show",
	&"region.buffer": "buffer.doyle.trade"
}

var _run: FullRunRegion = null
var _me: FullRunBot = null
var _tree: SceneTree = null


func _init(run: FullRunRegion, bot: FullRunBot) -> void:
	_run = run
	_me = bot
	_tree = bot.tree


## Buys as much as it can pay for. Goes there only for a trader who has some of it.
func buy(list: Dictionary[StringName, int]) -> void:
	var id: StringName = TRADERS.get(_run._here(), &"")
	if id == &"" or not _has_some(TradeDesk.current(_tree).stock_of(id), list):
		return
	if not await _run._visit(TraderDef.find(id).npc, [OPENERS[_run._here()]] as Array[String]):
		return
	var stage: TradeStage = TradeStage.current(_tree)
	if not await _me.bot.wait_until(stage.is_open, 3.0):
		var why: StringName = TradeDesk.current(_tree).refusal(id, _me.player())
		_run._log.say("%s does not trade, %s" % [id, why], _me.player())
		return
	var deal: TradeDeal = stage.screen.deal
	for item: StringName in list:
		_ask_for(deal, item, list[item] - _me.inventory().count_of(item))
	_pay(deal)
	var asked: int = deal.asked()
	var what: String = "  bought goods for %d from %s" % [asked, id]
	if deal.problem() != &"":
		what = "  no deal with %s: %d for %d, %s" % [id, deal.offered(), asked, deal.problem()]
	stage.screen.close_deal()
	stage.screen.close()
	await _me.bot.seconds(0.6)
	_run._log.say(what, _me.player())


func _has_some(stock: ItemGrid, list: Dictionary[StringName, int]) -> bool:
	return list.keys().any(
		func(item: StringName) -> bool:
			return _me.inventory().count_of(item) < list[item] and stock.count_of(item) > 0
	)


func _ask_for(deal: TradeDeal, item: StringName, count: int) -> void:
	var left: int = count
	for index: int in deal.stock.size():
		var stack: ItemStack = deal.stock.at(index)
		if left > 0 and stack != null and stack.item_id == item:
			left -= deal.add(deal.stock, index, left)


## Offers what it needs least, one after the other, until the trader is content.
func _pay(deal: TradeDeal) -> void:
	for is_dear: bool in [false, true]:
		for grid: ItemGrid in deal.own_grids():
			for index: int in grid.size():
				var stack: ItemStack = grid.at(index)
				if stack == null or _me.is_needed(stack) or _is_dear(stack) != is_dear:
					continue
				while deal.offered() < deal.asked() and deal.add(grid, index, 1) > 0:
					pass


func _is_dear(stack: ItemStack) -> bool:
	return _me._is_worth_keeping(stack)
