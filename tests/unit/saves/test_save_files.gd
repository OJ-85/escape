extends SavesFixture
## Files on disk: slots, damage, interrupted writes, older and newer versions.

const FIXTURE: String = "res://tests/unit/saves/fixtures/version_1.save"
const EXTRA_MIGRATION: String = "res://tests/unit/saves/fixtures/add_spare_lamp.gd"

var _loaded_section: Dictionary = {}


func before_each() -> void:
	super()
	_loaded_section = {}


func _save_day(slot: StringName, day: int) -> void:
	GameClock.set_time(day, 12.0)
	assert_true(saves.save_game(slot))


func _load_day(slot: StringName) -> int:
	GameClock.set_time(99, 12.0)
	assert_true(saves.load_game(slot))
	return GameClock.day()


func test_a_save_survives_a_restart() -> void:
	_save_day(&"slot_1", 4)
	var restarted: SaveFiles = SaveFiles.new()
	restarted.folder = FOLDER
	add_child_autofree(restarted)
	assert_true(restarted.has_slot(&"slot_1"))
	assert_eq(restarted.info(&"slot_1").day, 4)


func test_damaged_file_falls_back_to_the_previous_save() -> void:
	_save_day(&"slot_1", 1)
	_save_day(&"slot_1", 2)
	damage(path_of(&"slot_1"))
	watch_signals(saves)
	assert_eq(saves.info(&"slot_1").day, 1)
	assert_eq(_load_day(&"slot_1"), 1)
	assert_signal_emitted_with_parameters(saves, "recovered", [&"slot_1"])


func test_any_cut_or_flipped_byte_is_noticed() -> void:
	_save_day(&"slot_1", 1)
	var whole: PackedByteArray = FileAccess.get_file_as_bytes(path_of(&"slot_1"))
	for at: int in range(0, whole.size(), 7):
		write_bytes(path_of(&"cut"), whole.slice(0, at))
		assert_null(SaveFile.read(path_of(&"cut")), "cut at %d" % at)
		var flipped: PackedByteArray = whole.duplicate()
		flipped[at] = flipped[at] ^ 128
		write_bytes(path_of(&"flipped"), flipped)
		var read: SaveFile = SaveFile.read(path_of(&"flipped"))
		assert_null(read, "flipped at %d" % at)


## The test above meets this place only when the header has the right length.
func test_a_file_cut_right_after_its_header_is_noticed() -> void:
	_save_day(&"slot_1", 1)
	var whole: PackedByteArray = FileAccess.get_file_as_bytes(path_of(&"slot_1"))
	write_bytes(path_of(&"cut"), whole.slice(0, whole.find(10) + 1))
	assert_null(SaveFile.read(path_of(&"cut")))


func test_a_damaged_save_never_replaces_the_backup() -> void:
	_save_day(&"slot_1", 1)
	_save_day(&"slot_1", 2)
	damage(path_of(&"slot_1"))
	_save_day(&"slot_1", 3)
	damage(path_of(&"slot_1"))
	assert_eq(_load_day(&"slot_1"), 1)


func test_nothing_left_to_recover() -> void:
	_save_day(&"slot_1", 1)
	damage(path_of(&"slot_1"))
	assert_true(saves.info(&"slot_1").damaged)
	assert_eq(saves.problem_with(&"slot_1"), SaveFiles.Problem.DAMAGED)
	assert_false(saves.load_game(&"slot_1"))
	assert_null(saves.latest(), "continue is not offered")


func test_stopping_between_the_two_renames_loses_nothing() -> void:
	_save_day(&"slot_1", 1)
	_save_day(&"slot_1", 2)
	DirAccess.rename_absolute(path_of(&"slot_1"), path_of(&"slot_1") + SaveFile.NEW)
	assert_true(saves.has_slot(&"slot_1"))
	assert_eq(_load_day(&"slot_1"), 2)


func test_a_write_that_fails_keeps_the_old_save() -> void:
	_save_day(&"slot_1", 1)
	# A folder in the way makes the new file impossible to open.
	DirAccess.make_dir_absolute(path_of(&"slot_1") + SaveFile.NEW)
	GameClock.set_time(2, 12.0)
	assert_false(saves.save_game(&"slot_1"))
	DirAccess.remove_absolute(path_of(&"slot_1") + SaveFile.NEW)
	assert_eq(_load_day(&"slot_1"), 1)


func test_a_slot_cannot_leave_the_folder() -> void:
	assert_false(saves.save_game(&"../outside"))
	assert_push_error("cannot be the name of a save")


func test_version_1_save_loads() -> void:
	write_bytes(path_of(&"slot_1"), FileAccess.get_file_as_bytes(FIXTURE))
	var extra: ExtensionEntry = ExtensionEntry.new()
	extra.id = &"test.spare_lamp"
	extra.resource_path = EXTRA_MIGRATION
	saves.migrations = SaveMigrations.new([extra])
	assert_eq(_load_day(&"slot_1"), 3)
	assert_eq(Rng.run_seed, 77)
	assert_eq(saves.playtime_seconds, 0.0, "a section that version 1 did not have")
	assert_true(spawn_beacon(&"fixture.lamp").lit)
	assert_true(spawn_beacon(&"fixture.spare").lit, "added by the migration")
	spawn_beacon(&"fixture.taken")
	await wait_physics_frames(2)
	assert_eq(world.find_children("*", "ExampleBeacon", true, false).size(), 2)


func test_a_migration_runs_once() -> void:
	var extra: ExtensionEntry = ExtensionEntry.new()
	extra.id = &"test.spare_lamp"
	extra.resource_path = EXTRA_MIGRATION
	saves.migrations = SaveMigrations.new([extra])
	saves.save_game(&"slot_1")
	saves.load_game(&"slot_1")
	assert_false(saves.has_state(&"fixture.spare"))


func test_a_save_from_a_newer_game_is_refused_and_kept() -> void:
	var extra: ExtensionEntry = ExtensionEntry.new()
	extra.id = &"test.from_the_future"
	saves.migrations = SaveMigrations.new([extra])
	_save_day(&"slot_1", 5)
	saves.migrations = SaveMigrations.new([])
	assert_eq(saves.problem_with(&"slot_1"), SaveFiles.Problem.NEWER)
	assert_false(saves.load_game(&"slot_1"))
	assert_true(saves.has_slot(&"slot_1"))


func _section_state() -> Dictionary:
	return {"stage": 3}


func _load_section(state: Dictionary) -> void:
	_loaded_section = state


func test_a_system_that_starts_after_loading_gets_its_state() -> void:
	saves.register_section(&"test_quests", _section_state, _load_section)
	saves.save_game(&"slot_1")
	saves._sections.erase(&"test_quests")
	saves.load_game(&"slot_1")
	assert_eq(_loaded_section, {})
	saves.save_game(&"slot_2")
	saves.register_section(&"test_quests", _section_state, _load_section)
	assert_eq(_loaded_section, {"stage": 3.0})
	saves._sections.erase(&"test_quests")
	saves.load_game(&"slot_2")
	assert_true(saves._waiting.has(&"test_quests"), "kept by a save made without the system")


func test_a_stopped_system_is_left_out() -> void:
	var system: ExampleBeacon = (load(BEACON) as PackedScene).instantiate() as ExampleBeacon
	saves.register_section(&"test_stopped", system.save_state, system.load_state)
	saves.save_game(&"slot_1")
	system.free()
	assert_true(saves.load_game(&"slot_1"))
	assert_true(saves.save_game(&"slot_1"))


func test_menus_see_every_save_of_a_run() -> void:
	_save_day(&"slot_1", 1)
	_save_day(SaveFiles.keepsake_of(&"slot_1", 8), 8)
	saves.playtime_seconds = 90.0
	Rng.seed_run(-42)
	_save_day(SaveFiles.autosave_of(&"slot_1"), 9)
	_save_day(&"slot_2", 1)
	var found: Array[SaveInfo] = saves.saves_of(&"slot_1")
	assert_eq(found.size(), 3)
	assert_eq(found[0].kind, SaveInfo.AUTOSAVE)
	assert_eq(found[0].day, 9)
	assert_eq(found[0].hour, 12.0)
	assert_eq(found[0].run_seed, -42)
	assert_eq(found[0].playtime_seconds, 90.0)
	assert_eq(found[1].kind, SaveInfo.KEEPSAKE)
	assert_eq(found[2].kind, SaveInfo.MANUAL)
	assert_eq(saves.latest().id, &"slot_2")
	saves.delete_run(&"slot_1")
	assert_eq(saves.slots(), [&"slot_2"] as Array[StringName])


func test_only_the_newest_keepsakes_stay() -> void:
	for day: int in [8, 15, 22]:
		_save_day(SaveFiles.keepsake_of(&"slot_1", day), day)
	saves.trim_keepsakes(&"slot_1", 2)
	assert_false(saves.has_slot(SaveFiles.keepsake_of(&"slot_1", 8)))
	assert_eq(saves.slots().size(), 2)


func test_things_made_during_play_return_to_a_new_world() -> void:
	var beacon: ExampleBeacon = spawn_beacon(&"made")
	(beacon.get_node("Saveable") as Saveable).respawn_scene = BEACON
	beacon.switch()
	saves.save_game(&"slot_1")
	new_world()
	saves.load_game(&"slot_1")
	new_world()
	saves.load_game(&"slot_1")
	saves.respawn_missing(world)
	saves.respawn_missing(world)
	assert_eq(world.find_children("*", "ExampleBeacon", true, false).size(), 1)


func test_a_save_over_frames_keeps_the_moment_it_started() -> void:
	var record: Dictionary = {"note": "before"}
	saves.store_state(&"thing", record)
	var results: Array[Error] = []
	var save: Callable = func() -> void: results.append(await saves.save_over_frames(&"slot_1"))
	save.call()
	record["note"] = "after"
	assert_false(saves.has_slot(&"slot_1"), "nothing is written in the first frame")
	await wait_process_frames(4)
	assert_eq(results, [OK] as Array[Error])
	assert_true(saves.load_game(&"slot_1"))
	assert_eq(saves.get_state(&"thing")["note"], "before")


func test_a_save_over_frames_never_replaces_a_later_one() -> void:
	GameClock.set_time(1, 12.0)
	var results: Array[Error] = []
	var save: Callable = func() -> void: results.append(await saves.save_over_frames(&"slot_1"))
	save.call()
	_save_day(&"slot_1", 2)
	saves.delete_slot(&"slot_2")
	await wait_process_frames(4)
	assert_eq(results, [ERR_SKIP] as Array[Error])
	assert_eq(_load_day(&"slot_1"), 2)
