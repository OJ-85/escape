extends RegionStoryTest
## Opens runs that an older version saved, one in each region, as a player does after an update.
##
## The fixtures are from 7f82609, the evening of 2026-12-29, before the five regions were
## redrawn. They are a record of that version, so never renew them. A change that breaks this
## test breaks the saves people have: add a migration instead.

const FIXTURES: String = "res://tests/scenario/fullrun/fixtures/%s_2026_12_29.save"
const OLD_SLOT: StringName = &"slot_2"
## What each run held: the region, the day, the home and the chosen way out.
const RUNS: Array[Array] = [
	["millrace_signal", &"region.millrace", 9, &"hideout.millrace.firehouse", &"route.signal"],
	["brennock_signal", &"region.brennock", 13, &"hideout.brennock.cannery_loft", &"route.signal"],
	["stacks_river", &"region.stacks", 17, &"hideout.stacks.pilot_house", &"route.river"],
	["coldwater_under", &"region.coldwater", 24, &"hideout.coldwater.orchard_farm", &"route.under"],
	["buffer_paper", &"region.buffer", 27, &"hideout.buffer.last_house", &"route.paper"],
]


func test_a_run_of_an_older_version_goes_on(run: Array = use_parameters(RUNS)) -> void:
	var text: String = FileAccess.get_file_as_string(FIXTURES % run[0])
	assert_true(_saves.import_text(OLD_SLOT, text))
	assert_eq(_saves.problem_with(OLD_SLOT), SaveFiles.Problem.NONE)
	await _flow.load_save(OLD_SLOT)
	_settle_in()
	await _bot.seconds(1.0)
	_check(run, "opened")
	assert_true(_saves.save_game(OLD_SLOT))
	await _flow.load_save(OLD_SLOT)
	_settle_in()
	await _bot.seconds(1.0)
	_check(run, "saved by this version and opened again")


func _check(run: Array, when: String) -> void:
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, when)
	assert_eq(RegionService.current().region_id, run[1] as StringName, when)
	assert_eq(GameClock.day(), run[2] as int, when)
	var home: HideoutState = HideoutSystem.current(get_tree()).claimed()[0]
	assert_eq(home.id, run[3] as StringName, when)
	assert_eq(EscapeSystem.current(get_tree()).chosen, run[4] as StringName, when)
	var items: InventoryComponent = InventoryComponent.of(_bot.player)
	assert_eq(items.count_of(&"item.bandage"), 3, when)
	assert_eq(items.count_of(&"item.fire_axe"), 1, when)
	var play: RegionPlay = RegionPlay.current(get_tree())
	var cell: Vector2i = play.plan.world_to_cell(_bot.player.global_position)
	assert_true(play.fill.is_walkable(cell), "the player stands on open ground, " + when)
