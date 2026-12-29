extends ScenarioTest
## The player makes things by hand, at a workbench and on a stove, with buttons only.

var _box: CraftingSandbox = null
var _screen: CraftingScreen:
	get:
		return CraftingLayer.current(get_tree()).screen


func before_each() -> void:
	await open_sandbox("crafting")
	_box = sandbox as CraftingSandbox


func after_each() -> void:
	GameClock.reset()
	super()


## Sends a real event, because menus listen to events and not to action states.
func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(3)


func _count(id: StringName) -> int:
	return InventoryComponent.of(bot.player).count_of(id)


func _system() -> CraftingSystem:
	return CraftingSystem.current(get_tree())


## Moves down the list until a recipe has the focus, then presses it.
func _choose(recipe: StringName) -> void:
	for step: int in 40:
		if get_viewport().gui_get_focus_owner() == _screen.page.button_of(recipe):
			await _tap(&"ui_accept")
			return
		await _tap(&"ui_down")
	fail_test("%s cannot be reached" % recipe)


func test_a_bandage_in_the_field() -> void:
	var cloth: int = _count(&"item.cloth")
	await bot.press(&"craft")
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	assert_eq(_screen.tabs.page_count(), 1, "no workbench pages")
	await _choose(&"recipe.bandage")
	assert_eq(_count(&"item.cloth"), cloth - 2)
	assert_eq(_count(&"item.bandage"), 0, "it takes time")
	await _tap(&"ui_cancel")
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_true(await bot.wait_until(func() -> bool: return _count(&"item.bandage") == 1, 8.0))


func test_a_weapon_at_the_bench() -> void:
	var bench: CraftingBench = _box.bench(CraftingStation.WORKBENCH)
	assert_true(await bot.use(bench))
	assert_eq(_screen.station, bench.station())
	assert_gt(_screen.tabs.page_count(), 1, "weapon repair is here too")
	await _choose(&"recipe.fire_axe")
	assert_true(bench.station().jobs.is_empty(), "tier 1 is not enough")
	await _tap(&"ui_cancel")
	assert_true(await bot.use(bench))
	await _choose(&"recipe.baseball_bat")
	assert_eq(bench.station().jobs.size(), 1)
	await _tap(&"ui_cancel")
	assert_true(await bot.wait_until(func() -> bool: return bench.station().jobs.is_empty(), 30.0))
	assert_eq(_count(&"item.baseball_bat"), 0, "it lies on the workbench")
	assert_true(await bot.use(bench))
	assert_eq(_count(&"item.baseball_bat"), 1)
	assert_null(_screen, "taking is quick")


func test_a_shock_plate_needs_a_better_bench_and_the_generator() -> void:
	var bench: CraftingBench = _box.bench(CraftingStation.WORKBENCH)
	var recipe: RecipeDef = RecipeDef.by_id(&"recipe.trap_shock")
	Debug.execute("learn electrics")
	Debug.execute("bench 3")
	assert_true(_system().start(bench.station(), recipe, InventoryComponent.of(bot.player)))
	await bot.seconds(2.0)
	assert_eq(bench.station().jobs[0].done, 0.0)
	Debug.execute("hideout fuel 10")
	Debug.execute("hideout on")
	await bot.seconds(2.0)
	assert_gt(bench.station().jobs[0].done, 1.0)
	# Sleeping moves the clock an hour at a time.
	GameClock.advance(recipe.minutes)
	await bot.frames(2)
	assert_eq(bench.station().tray.size(), 1)


func test_a_meal_on_the_stove() -> void:
	var stove: CraftingBench = _box.bench(CraftingStation.STOVE)
	assert_true(await bot.use(stove))
	await _choose(&"recipe.water_bottle")
	await _tap(&"ui_cancel")
	GameClock.advance(30.0)
	await bot.frames(3)
	assert_true(await bot.use(stove))
	assert_eq(_count(&"item.water_bottle"), 1)
	assert_true(await bot.use(stove))
	await _choose(&"recipe.hot_meal")
	await _tap(&"ui_cancel")
	GameClock.advance(30.0)
	await bot.frames(3)
	assert_true(await bot.use(stove))
	assert_eq(_count(&"item.hot_meal"), 2)


func test_the_pause_menu_has_the_page_for_a_gamepad() -> void:
	await bot.press(&"pause")
	var pages: Array[Node] = get_tree().root.find_children("*", "CraftingPage", true, false)
	assert_eq(pages.size(), 1)
	assert_eq((pages[0] as CraftingPage).station, _system().hands())
	await _tap(&"ui_cancel")


func test_a_save_brings_the_work_back() -> void:
	var station: CraftingStation = _box.bench(CraftingStation.WORKBENCH).station()
	var inventory: InventoryComponent = InventoryComponent.of(bot.player)
	assert_true(_system().upgrade(station, inventory))
	assert_true(_system().start(station, RecipeDef.by_id(&"recipe.uv_lamp"), inventory))
	await bot.seconds(1.0)
	assert_true(Services.save.save_game(&"test"))
	_system().cancel(station, 0, inventory)
	station.tier = 4
	assert_true(Services.save.load_game(&"test"))
	await bot.frames(2)
	assert_eq(station.tier, 2)
	assert_eq(station.jobs[0].recipe.id, &"recipe.uv_lamp")
	assert_gt(station.jobs[0].done, 0.5)


func test_the_workshop_belongs_to_whoever_claims_it() -> void:
	var bench: CraftingBench = _box.bench(CraftingStation.WORKBENCH)
	var interactable: Interactable = bench.get_node("Interactable") as Interactable
	assert_true(interactable.can_interact(bot.player))
	var home: HideoutState = HideoutSystem.current(get_tree()).state_of(bench.station().hideout_id)
	home.is_claimed = false
	assert_false(interactable.can_interact(bot.player))
