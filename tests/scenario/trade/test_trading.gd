extends ScenarioTest
## The player speaks with a trader, makes a deal with buttons only, and is turned away.

var stage: TradeStage = null
var inventory: InventoryComponent = null


func before_each() -> void:
	await open_sandbox("trade")
	stage = TradeStage.current(get_tree())
	inventory = InventoryComponent.of(sandbox.player)


## Sends a real event, because menus listen to events and not to action states.
func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(3)


func _slot(grid: ItemGrid, id: StringName) -> TradeSlot:
	for index: int in grid.size():
		if grid.at(index) != null and grid.at(index).item_id == id:
			return stage.screen.slot_of(grid, index)
	return null


func _talk() -> void:
	assert_true(await bot.use(sandbox.world.find_child("Hollis", true, false) as Node2D))


func test_a_deal_from_the_first_word_to_the_last() -> void:
	await _talk()
	var talk: DialogueStage = DialogueStage.current(get_tree())
	assert_true(talk.is_open())
	while talk.is_open():
		await _tap(JOY_BUTTON_A)
	await wait_physics_frames(5)
	assert_true(stage.is_open(), "the first answer opens the trade")
	assert_true(get_tree().paused)

	var deal: TradeDeal = stage.screen.deal
	_slot(deal.stock, &"item.bandage").grab_focus()
	await _tap(JOY_BUTTON_A)
	assert_eq(deal.asked(), deal.price(deal.stock, _slot(deal.stock, &"item.bandage").index))
	_slot(inventory.backpack, &"item.scrap").grab_focus()
	await _tap(JOY_BUTTON_X)
	assert_eq(deal.chosen(inventory.backpack, 1), 14, "the whole stack")
	await _tap(JOY_BUTTON_X)
	assert_eq(deal.offered(), 0, "and back")
	_slot(inventory.backpack, &"item.suppressant").grab_focus()
	await _tap(JOY_BUTTON_A)
	assert_eq(deal.problem(), &"")
	stage.screen._agree.grab_focus()
	await _tap(JOY_BUTTON_A)
	assert_eq(inventory.count_of(&"item.bandage"), 1)
	assert_eq(inventory.count_of(&"item.suppressant"), 0)

	await _tap(JOY_BUTTON_B)
	await wait_physics_frames(5)
	assert_false(stage.is_open())
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func test_leaving_the_table_moves_nothing() -> void:
	stage.open(&"trader.samples.hollis")
	var deal: TradeDeal = stage.screen.deal
	var before: int = deal.stock.count_of(&"item.bandage")
	deal.add(deal.stock, _slot(deal.stock, &"item.bandage").index, 1)
	deal.add(inventory.backpack, _slot(inventory.backpack, &"item.suppressant").index, 1)
	await _tap(JOY_BUTTON_B)
	assert_false(stage.is_open())
	assert_eq(deal.stock.count_of(&"item.bandage"), before)
	assert_eq(inventory.count_of(&"item.suppressant"), 1)


func _infect(amount: float) -> void:
	MeterComponent.of(sandbox.player, &"viral_load").value = amount
	await wait_physics_frames(3)


func test_an_infected_player_pays_more() -> void:
	var desk: TradeDesk = TradeDesk.current(get_tree())
	await _infect(0.0)
	var clean: TradeDeal = desk.begin(&"trader.samples.hollis", sandbox.player)
	await _infect(60.0)
	var infected: TradeDeal = desk.begin(&"trader.samples.hollis", sandbox.player)
	assert_gt(infected.price(infected.stock, 0), clean.price(clean.stock, 0))


func test_the_infected_are_turned_away() -> void:
	await _infect(90.0)
	assert_null(TradeDesk.current(get_tree()).begin(&"trader.samples.hollis", sandbox.player))
	watch_signals(Events.ui)
	stage.open(&"trader.samples.hollis")
	assert_false(stage.is_open())
	assert_signal_emitted_with_parameters(
		Events.ui, "toast_requested", [&"trade.refuse.infected", {}]
	)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
