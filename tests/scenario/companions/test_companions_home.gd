extends ScenarioTest
## Orders, wounds, work about the house, and nights with people in it.

const TEO: StringName = CompanionWitness.TEO
const THOLE: StringName = CompanionWitness.THOLE
const OUTSIDE: Vector2 = Vector2(0, 260)

var _box: HideoutSandbox = null


func before_each() -> void:
	await open_sandbox("companions")
	_box = sandbox as HideoutSandbox
	await bot.seconds(0.5)


func after_each() -> void:
	GameClock.reset()
	super()


func _system() -> CompanionSystem:
	return CompanionSystem.current(get_tree())


func _state(npc_id: StringName) -> CompanionState:
	return _system().state_of(npc_id)


func _brain(npc_id: StringName) -> CompanionBrain:
	return CompanionBrain.of(_system().find(npc_id))


func _husk(at: Vector2) -> Infected:
	return InfectedSystem.current(get_tree()).spawn(&"enemy.husk", at, Layers.Level.STREET)


func _is_home(npc_id: StringName) -> bool:
	var body: Npc = _system().find(npc_id)
	return (
		_state(npc_id).is_safe
		and body != null
		and _system().household.covers(body.global_position, Layers.Level.STREET)
	)


func test_whoever_is_sent_home_lives_there() -> void:
	assert_true(_is_home(THOLE), "sent home from inside the house")
	assert_eq(_state(THOLE).role, &"watch", "does what they are good at")
	assert_eq(_state(TEO).order, CompanionState.FOLLOW)
	assert_true(StoryRules.is_met({"if": "companion", "npc": String(THOLE), "state": "safe"}))
	# Teo walks home alone, out of sight, while the player is elsewhere.
	sandbox.player.call(&"place", Vector2(900, 700), Layers.Level.STREET)
	assert_true(await bot.wait_until(func() -> bool: return _brain(TEO) != null, 3.0))
	await bot.seconds(1.0)
	assert_lt(_system().find(TEO).global_position.distance_to(bot.player.global_position), 200.0)
	assert_true(_system().give_order(TEO, CompanionState.HOME))
	sandbox.player.call(&"place", Vector2(-96, -16), Layers.Level.STREET)
	GameClock.running = true
	assert_true(await bot.wait_until(func() -> bool: return _is_home(TEO), 60.0))


func test_waiting_and_hiding() -> void:
	sandbox.player.call(&"place", OUTSIDE, Layers.Level.STREET)
	await bot.seconds(1.0)
	_system().give_order(TEO, CompanionState.WAIT)
	var spot: Vector2 = _system().find(TEO).global_position
	await bot.go_to(OUTSIDE + Vector2(260, 0), 20.0, 10.0)
	await bot.seconds(2.0)
	assert_lt(_system().find(TEO).global_position.distance_to(spot), 16.0, "waits")
	_system().give_order(TEO, CompanionState.HIDE)
	assert_true(
		await bot.wait_until(func() -> bool: return _brain(TEO).is_hidden(), 12.0), "found cover"
	)
	HealthComponent.of(bot.player).invulnerable = true
	var hidden_at: Vector2 = _system().find(TEO).global_position
	var husk: Infected = _husk(hidden_at + Vector2(0, 80))
	await bot.seconds(4.0)
	assert_ne(husk.perception.target, _system().find(TEO), "nobody finds who hides")
	assert_eq(_state(TEO).health, -1.0 if _state(TEO).health < 0.0 else 80.0)
	husk.free()
	_system().give_order(TEO, CompanionState.FOLLOW)
	assert_true(
		await bot.wait_until(
			func() -> bool:
				return (
					_system().find(TEO).global_position.distance_to(bot.player.global_position)
					< 130.0
				),
			15.0
		),
		"comes along again"
	)


func test_somebody_who_goes_down_can_be_helped_up() -> void:
	Debug.execute("companion companions.teo down")
	await bot.seconds(0.3)
	assert_true(_state(TEO).is_down())
	assert_false(_system().give_order(TEO, CompanionState.WAIT), "not while down")
	var help: Interactable = null
	for node: Node in _system().find(TEO).get_children():
		if node is Interactable and (node as Interactable).prompt_key == &"companions.help_up":
			help = node as Interactable
	assert_true(await bot.go_to(help.global_position, 30.0, 10.0))
	await bot.hold(&"interact", 2.5)
	assert_false(_state(TEO).is_down(), "helped up")
	assert_true(StoryRules.is_met({"if": "companion", "npc": String(TEO), "state": "hurt"}))


func test_somebody_who_gets_no_help_dies_for_good() -> void:
	Debug.execute("companion companions.teo down")
	await bot.seconds(0.3)
	_state(TEO).down_left = 0.5
	await bot.seconds(1.5)
	assert_true(_state(TEO).is_dead)
	assert_true(StoryRules.is_met({"if": "companion", "npc": String(TEO), "state": "dead"}))
	var data: Dictionary = _system().save_state()
	_system().load_state(data)
	await bot.seconds(1.0)
	assert_null(_system().find(TEO), "does not come back with the save")


func test_a_siege_with_people_in_the_house() -> void:
	_system().give_order(TEO, CompanionState.HOME)
	Debug.execute("hideout board")
	Debug.execute("hideout fuel 0")
	GameClock.set_time(1, 23.0)
	GameClock.running = true
	watch_signals(Events.ui)
	_box.besiege(3)
	var places: Array[HideoutBarricade] = _system().household.barricades()
	var lowest: float = 1.0
	var mended: bool = false
	var before: Dictionary[HideoutBarricade, float] = {}
	while GameClock.is_night() and not HealthComponent.of(bot.player).is_dead():
		await bot.seconds(0.5)
		for place: HideoutBarricade in places:
			var health: HealthComponent = HealthComponent.of(place)
			mended = mended or (place.is_built and health.health > before.get(place, INF))
			before[place] = health.health
			lowest = minf(lowest, health.health / health.max_health)
	gut.p("weakest boards %.2f, night over at %.1f" % [lowest, GameClock.hour()])
	assert_true(mended, "Teo mends the boards without being told")
	assert_signal_emitted(Events.ui, "subtitle_requested", "Anneke calls out what she sees")
	for npc_id: StringName in [TEO, THOLE]:
		assert_false(_state(npc_id).is_dead or _state(npc_id).is_down(), npc_id)
		assert_true(_is_home(npc_id), npc_id)


func test_when_the_house_falls_they_take_cover() -> void:
	_system().give_order(TEO, CompanionState.HOME)
	await bot.seconds(1.0)
	GameClock.set_time(1, 23.0)
	HealthComponent.of(bot.player).invulnerable = true
	for place: HideoutBarricade in _system().household.barricades():
		if place.host is MapDoor:
			(place.host as MapDoor).open()
	_box.besiege(4)
	await bot.seconds(25.0)
	for npc_id: StringName in [TEO, THOLE]:
		assert_false(_state(npc_id).is_dead or _state(npc_id).is_down(), npc_id)
		assert_true(_brain(npc_id).is_hidden(), "%s is in cover" % npc_id)


func test_their_work_is_in_the_stash_in_the_morning() -> void:
	_system().give_order(TEO, CompanionState.HOME)
	await bot.seconds(1.0)
	_system().give_role(TEO, &"forage")
	watch_signals(Events.ui)
	GameClock.set_time(1, 4.0)
	GameClock.running = true
	assert_true(
		await bot.wait_until(func() -> bool: return GameClock.phase() == GameClock.DAWN, 180.0)
	)
	await bot.seconds(1.5)
	assert_signal_emitted(Events.ui, "toast_requested")
	var stash: HideoutStash = sandbox.find_children("*", "HideoutStash", true, false)[0]
	var found: int = 0
	for index: int in ItemStorage.of(stash).grid.size():
		found += 1 if ItemStorage.of(stash).grid.at(index) != null else 0
	assert_gt(found, 0, "something new in the stash")


func test_everything_survives_a_save() -> void:
	_system().give_order(TEO, CompanionState.WAIT)
	_system().heal(THOLE, 1.0)
	HealthComponent.of(_system().find(TEO)).health = 31.0
	await bot.frames(2)
	var text: String = JSON.stringify(_system().save_state())
	var at: Vector2 = _system().find(TEO).global_position
	Debug.execute("companion companions.teo follow")
	Debug.execute("companion companions.thole die")
	await bot.seconds(0.5)
	_system().load_state(JSON.parse_string(text) as Dictionary)
	await bot.seconds(1.0)
	assert_eq(_state(TEO).order, CompanionState.WAIT)
	assert_lt(_system().find(TEO).global_position.distance_to(at), 16.0)
	assert_eq(HealthComponent.of(_system().find(TEO)).health, 31.0)
	assert_true(_is_home(THOLE))
	assert_eq(JSON.stringify(_system().save_state()), text, "the same again")
