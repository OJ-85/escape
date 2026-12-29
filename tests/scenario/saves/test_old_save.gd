extends RegionStoryTest
## Opens a real run that an older version saved, as a player does after an update.
##
## The fixture is from da69850, which was the browser version of 2026-12-29: day 3 in Millrace,
## five places seen, at the bed of a claimed hideout. It is a record of that version, so never
## renew it. A change that breaks this test breaks the saves people have: add a migration instead.

const OLD: String = "res://tests/scenario/saves/fixtures/millrace_2026_12_29.save"
const OLD_SLOT: StringName = &"slot_2"


func _continue_old() -> void:
	assert_true(_saves.import_text(OLD_SLOT, FileAccess.get_file_as_string(OLD)))
	assert_eq(_saves.problem_with(OLD_SLOT), SaveFiles.Problem.NONE)
	await _flow.load_save(OLD_SLOT)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	_settle_in()
	await _bot.seconds(1.0)


func test_a_run_of_an_older_version_goes_on() -> void:
	await _continue_old()
	assert_eq(RegionService.current().region_id, &"region.millrace")
	assert_eq(GameClock.day(), 3)
	var items: InventoryComponent = InventoryComponent.of(_bot.player)
	assert_eq(items.count_of(&"item.bandage"), 3)
	assert_eq(items.count_of(&"item.scrap"), 7)
	var at: Vector2 = _bot.player.global_position
	var maps: Array[Node] = get_tree().get_nodes_in_group(MapLocation.GROUP)
	assert_true(
		maps.any(func(map: Node) -> bool: return (map as MapLocation).bounds().has_point(at)),
		"the player stands on a map"
	)
	assert_eq(HideoutSystem.current(get_tree()).claimed().size(), 1, "the home is still theirs")
	# Saved again, it is a save of this version.
	assert_true(_saves.save_game(OLD_SLOT))
	await _flow.load_save(OLD_SLOT)
	assert_eq(GameClock.day(), 3)


## Rooms seen in the run played before are not known in the old one.
func test_an_old_run_starts_with_every_room_unseen() -> void:
	await _open(&"region.millrace")
	assert_false(SeenRooms.current().save_state().is_empty(), "the new run has looked around")
	var known: Array = SeenRooms.current().save_state().keys()
	await _flow.open_menu()
	await _continue_old()
	for id: String in SeenRooms.current().save_state():
		assert_does_not_have(known, id)


## Everybody had a light then. Now it takes a torch, so they get one.
func test_an_old_run_keeps_its_light() -> void:
	await _continue_old()
	var items: InventoryComponent = InventoryComponent.of(_bot.player)
	assert_eq(items.worn(ArsenalEffects.LIGHT_SLOT).item_id, ArsenalEffects.TORCH)
	var torch: TorchLight = TorchLight.of(_bot.player)
	torch.switch(true)
	assert_true(torch.enabled)
	# Given once: who loses it afterwards has to find another.
	items.equipment.clear()
	assert_true(_saves.save_game(OLD_SLOT))
	await _flow.load_save(OLD_SLOT)
	await _bot.seconds(1.0)
	items = InventoryComponent.of(_bot.player)
	assert_null(items.worn(ArsenalEffects.LIGHT_SLOT))
