extends EndingsFlowTest
## A real run with a stand-in for Steam: what the player does reaches Steam.

const FOLDER_OF_RECORD: String = "user://test_steam_record"

var _steam: FakeSteam = null
var _service: AchievementService = null
var _usual: AchievementRecord = null


func before_each() -> void:
	super()
	_steam = FakeSteam.new()
	_steam.knows_all()
	(Services.platform as SteamPlatform).begin(_steam, 480)
	_service = AchievementService.current()
	_usual = _service.record
	DirAccess.make_dir_recursive_absolute(FOLDER_OF_RECORD)
	_service.record = AchievementRecord.of_user("test", FOLDER_OF_RECORD)


func after_each() -> void:
	super()
	(Services.platform as SteamPlatform).end()
	_steam.free()
	_service.record = _usual
	for file: String in DirAccess.get_files_at(FOLDER_OF_RECORD):
		DirAccess.remove_absolute(FOLDER_OF_RECORD.path_join(file))
	DirAccess.remove_absolute(FOLDER_OF_RECORD)


func _kill(enemy: StringName, by_player: bool) -> void:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var player: Node2D = StoryRule.player()
	system.spawn(enemy, player.global_position + Vector2(300, 0), Layers.Level.STREET)
	await wait_physics_frames(3)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.def_id == enemy:
			var hit: DamageInfo = DamageInfo.create(99999.0, DamageInfo.BLUNT)
			hit.team = Groups.PLAYER if by_player else &"nobody"
			HealthComponent.of(infected).apply_damage(hit)
	await wait_physics_frames(3)


func test_a_run_unlocks_what_the_player_earns() -> void:
	await _flow.new_game(SLOT, 5)
	assert_eq(_steam.presence["steam_display"], "#presence_day")
	assert_string_contains(_steam.presence["region"], "millrace")
	assert_eq(_steam.unlocked(), [], "nothing for just starting")

	await _kill(&"enemy.nightjar", false)
	assert_eq(_steam.unlocked(), [], "the player did not do it")
	await _kill(&"enemy.nightjar", true)
	assert_eq(_steam.unlocked(), ["NIGHTJAR"])
	assert_eq(_service.record.progress(&"achievement.hundred"), 1)

	GameClock.advance_to_hour(23.5)
	await wait_process_frames(3)
	assert_eq(_steam.presence["steam_display"], "#presence_night")
	HealthComponent.of(StoryRule.player()).invulnerable = true
	GameClock.advance_to_hour(6.5)
	await wait_process_frames(3)
	assert_has(_steam.unlocked(), "FIRST_NIGHT")

	Events.progress.ending_reached.emit(&"river")
	await wait_process_frames(5)
	assert_has(_steam.unlocked(), "RIVER")
	assert_does_not_have(_steam.unlocked(), "HARSH", "that was a Standard run")
	assert_eq(_service.record.progress(&"achievement.every_way"), 1)
	assert_eq(_steam.presence["steam_display"], "#presence_ending")
	assert_gt(_steam.stored, 0)


func test_every_achievement_can_be_unlocked() -> void:
	await _flow.new_game(SLOT, 5)
	for def: AchievementDef in AchievementDef.all():
		if def.on == &"" or not def.when.is_empty():
			# These ask the run, which the tests of the conditions cover.
			_service._earn(def)
			continue
		for index: int in def.count:
			var what: String = def.only[index % def.only.size()] if def.only else "any.*"
			_service.note(def.on, StringName(what.replace("*", str(index))))
	assert_eq(_steam.unlocked().size(), 40)


func test_the_overlay_pauses_the_game() -> void:
	await _flow.new_game(SLOT, 5)
	_steam.overlay_toggled.emit(true, true, 480)
	await wait_process_frames(4)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	_steam.overlay_toggled.emit(false, true, 480)
	await wait_process_frames(4)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED, "the player decides when to go on")
	GameFlow.change_to(GameFlow.State.PLAYING)


func test_an_older_run_catches_up() -> void:
	await _flow.new_game(SLOT, 5)
	(DenSystem.current(get_tree())).state_of(&"den.millrace.clinic").is_cleared = true
	_service.catch_up()
	assert_has(_steam.unlocked(), "FIRST_DEN")
	_service.catch_up()
	assert_eq(_service.record.progress(&"achievement.all_dens"), 1)


func test_nothing_is_earned_outside_a_run() -> void:
	_service.note(&"den", &"den.millrace.clinic")
	assert_eq(_steam.unlocked(), [])
