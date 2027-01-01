extends ScenarioTest
## False ripples, phantoms, the sense for infected and the choice of a mutation, in play.

var _meter: MeterComponent = null
var _visions: ViralVisions = null


func after_each() -> void:
	Content.tuning(&"viral").clear_overrides()
	super()


func _open(viral_load: float) -> void:
	await open_sandbox("viral")
	Extensions.attach(&"play_systems", sandbox)
	_visions = ViralVisions.current(get_tree())
	_meter = MeterComponent.of(sandbox.player, MeterComponent.VIRAL_LOAD)
	_meter.value = viral_load
	await seconds(0.1)


func _layer() -> ViralChoiceLayer:
	return sandbox.find_children("*", "ViralChoiceLayer", true, false)[0] as ViralChoiceLayer


func test_a_phantom_neither_harms_nor_blocks() -> void:
	await _open(60.0)
	watch_signals(Events.combat)
	watch_signals(Events.senses)
	var phantom: ViralPhantom = _visions.show_phantom()
	assert_not_null(phantom)
	assert_eq(phantom.find_children("*", "CollisionObject2D", true, false).size(), 0)
	assert_false(phantom.is_in_group(Groups.INFECTED) or phantom.is_in_group(Groups.ENTITY))
	await seconds(1.0)
	assert_gt(phantom.modulate.a, 0.5, "it can be seen")
	# Straight through the place where it stands, and out on the other side.
	var there: Vector2 = phantom.global_position
	var beyond: Vector2 = there + sandbox.player.global_position.direction_to(there) * 40.0
	assert_true(await walk_to(beyond), "nothing stops the player")
	await seconds(1.0)
	assert_false(is_instance_valid(phantom), "gone when the player came close")
	assert_eq(HealthComponent.of(sandbox.player).health, 100.0)
	assert_signal_not_emitted(Events.combat, "entity_damaged")
	assert_signal_not_emitted(Events.combat, "attack_started")


func test_false_ripples_start_with_attuned_and_reach_no_infected() -> void:
	Content.tuning(&"viral").override("states.attuned.effects", {"false_ripples_per_minute": 60.0})
	await _open(0.0)
	var events: AudioEvents = Events.domain(&"audio") as AudioEvents
	watch_signals(events)
	watch_signals(Events.senses)
	await seconds(3.0)
	assert_signal_not_emitted(events, "ripple_requested")
	_meter.value = 30.0
	await seconds(5.0)
	assert_signal_emitted(events, "ripple_requested")
	assert_signal_not_emitted(Events.senses, "noise_emitted")


func test_infected_behind_a_wall_are_felt() -> void:
	await _open(30.0)
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	# The wall of the yard stands between this place and the player.
	var husk: Infected = system.spawn(
		&"enemy.husk", Vector2(-184, -96), Layers.Level.STREET, &"", true
	)
	husk.process_mode = Node.PROCESS_MODE_DISABLED
	var sense: ViralSense = sandbox.find_children("*", "ViralSense", true, false)[0] as ViralSense
	await seconds(0.2)
	assert_eq(sense.felt.size(), 0, "out of reach at 6.5 metres")
	ViralLoad.of(sandbox.player).choose(ViralMutationDef.find(&"mutation.long_sense"))
	await seconds(0.2)
	assert_eq(sense.felt.size(), 1)
	_meter.value = 0.0
	await seconds(0.2)
	assert_eq(sense.felt.size(), 0)


func test_the_choice_waits_for_calm_and_pauses_the_game() -> void:
	await _open(30.0)
	await seconds(2.0)
	assert_null(_layer().screen, "not at once")
	await seconds(3.0)
	assert_not_null(_layer().screen)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	await press(&"ui_accept")
	if _layer().screen != null:
		_layer().screen._pick(ViralMutationDef.offered_by(ViralLoad.ATTUNED)[0])
	await seconds(0.2)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_eq(ViralLoad.of(sandbox.player).mutations.size(), 1)


func test_holding_the_change_back_asks_again_the_next_day() -> void:
	await _open(30.0)
	_layer().open()
	await wait_process_frames(2)
	_layer().screen.close()
	await seconds(6.0)
	assert_null(_layer().screen)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	Events.world.day_started.emit(2)
	await seconds(5.0)
	assert_not_null(_layer().screen)


func test_a_choice_never_opens_while_hunted() -> void:
	await _open(30.0)
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var husk: Infected = system.spawn(&"enemy.husk", Vector2(96, 0), Layers.Level.STREET)
	husk.perception.alert_to(sandbox.player)
	husk.set_state(Infected.State.CHASE)
	HealthComponent.of(sandbox.player).invulnerable = true
	await seconds(6.0)
	assert_null(_layer().screen)


func test_only_the_picture_of_a_phantom_hesitates() -> void:
	await _open(60.)
	var phantom := _visions.show_phantom()
	assert_not_null(phantom)
	var rig := phantom.get_child(0) as ArtRig
	assert_eq(rig._only_gait, &"walk")
	await seconds(1.02)
	assert_lt(rig.position.x, -Units.m(.12))
	assert_lt(rig.rotation, -.25)
	await seconds(.44)
	assert_almost_eq(rig.position.x, 0., .01)
	assert_false(phantom.is_in_group(Groups.INFECTED))
