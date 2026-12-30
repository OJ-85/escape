extends ScenarioTest
## People in a walled yard: they talk, keep their hours, die for good and are saved.

const ABEL: StringName = &"npc.samples.abel"
const MAE: StringName = &"npc.samples.mae"

var people: NpcSystem = null


func before_each() -> void:
	await open_sandbox("npc")
	people = NpcSystem.current(get_tree())
	people.update()


func _spot(place: StringName) -> Vector2:
	return StorySpot.find(get_tree(), place).position


func _is_at(npc_id: StringName, place: StringName) -> bool:
	var npc: Npc = people.find(npc_id)
	return npc != null and npc.global_position.distance_to(_spot(place)) < 32.0


func _hit_by_player(npc: Npc, amount: float) -> void:
	var hit: DamageInfo = DamageInfo.create(amount, &"blunt", bot.player, &"player")
	HealthComponent.of(npc).apply_damage(hit)


func test_speaking_with_someone_behind_a_door() -> void:
	watch_signals(StoryEvents.bus())
	assert_true(await bot.use(people.find(MAE)))
	var stage: DialogueStage = DialogueStage.current(get_tree())
	assert_true(stage.is_open())
	assert_eq(stage.screen.runner.def.id, &"dialogue.samples.mae")


func test_somebody_beside_a_shut_door_does_not_keep_it_shut() -> void:
	var door: MapDoor = sandbox.find_children("*", "MapDoor", true, false)[0] as MapDoor
	var abel: Npc = people.find(ABEL)
	abel.set_physics_process(false)
	var into: Vector2 = Vector2.DOWN if door.marker.text("axis") != "y" else Vector2.RIGHT
	bot.player.global_position = door.global_position + into * 24.0
	abel.global_position = bot.player.global_position + into.orthogonal() * 40.0
	await wait_physics_frames(4)
	var interactor: Interactor = Interactor.of(bot.player)
	assert_eq(interactor.target, door.interactable)
	door.open()
	await wait_physics_frames(4)
	assert_eq(Components.entity_of(interactor.target), abel, "an open door is in nobody's way")


func test_people_walk_to_where_the_hour_wants_them() -> void:
	assert_true(_is_at(ABEL, &"samples.bench"), "it is noon")
	await bot.navigation_settled()
	GameClock.set_time(1, 22.0)
	assert_true(await bot.wait_until(_is_at.bind(ABEL, &"samples.fire"), 30.0))
	GameClock.set_time(1, 3.0)
	people.update()
	assert_not_null(people.find(ABEL), "nobody vanishes in plain sight")
	bot.player.global_position = Vector2(1000.0, 60.0)
	people.update()
	assert_null(people.find(ABEL))


func test_nobody_talks_to_an_enemy() -> void:
	watch_signals(StoryEvents.bus())
	Factions.current(get_tree()).change(&"faction.holdouts", -100)
	people.find(ABEL).talk()
	assert_false(DialogueStage.current(get_tree()).is_open())
	assert_signal_not_emitted(StoryEvents.bus(), "npc_talked")


func test_the_dead_stay_dead_and_the_essential_do_not_die() -> void:
	_hit_by_player(people.find(MAE), 500.0)
	assert_eq(HealthComponent.of(people.find(MAE)).health, 1.0)
	assert_true(Services.save.save_game(&"before"))
	_hit_by_player(people.find(ABEL), 500.0)
	assert_false(people.is_alive(ABEL))
	assert_false(StoryRules.is_met({"if": "npc_alive", "npc": String(ABEL)}))
	assert_lt(Factions.current(get_tree()).reputation(&"faction.holdouts"), -30)
	assert_true(Services.save.save_game(&"after"))
	Services.save.load_game(&"before")
	people.update()
	assert_true(people.is_alive(ABEL))
	assert_eq(HealthComponent.of(people.find(MAE)).health, 1.0, "wounds are saved")
	Services.save.load_game(&"after")
	people.update()
	assert_null(people.find(ABEL))


func test_a_radio_message_and_a_call() -> void:
	var radio: NpcRadio = NpcRadio.current(get_tree())
	watch_signals(Events.ui)
	watch_signals(StoryEvents.bus())
	radio.send(&"dialogue.samples.broadcast")
	await seconds(2.0)
	assert_signal_emit_count(Events.ui, "subtitle_requested", 1)
	Services.save.save_game(&"mid_message")
	assert_true(await bot.wait_until(func() -> bool: return not radio.is_busy(), 20.0))
	assert_eq(radio.history.size(), 2)
	assert_signal_emitted(StoryEvents.bus(), "conversation_ended")
	assert_true(QuestLog.current(get_tree()).has_flag(&"samples.heard_broadcast"))
	var sets: Array[Node] = sandbox.find_children("*", "NpcRadioSet", true, false)
	assert_true(await bot.use(sets[0] as Node2D))
	var stage: DialogueStage = DialogueStage.current(get_tree())
	assert_eq(stage.screen.runner.def.id, &"dialogue.samples.call")
	stage.screen.close()
	Services.save.load_game(&"mid_message")
	assert_true(radio.is_busy(), "an interrupted message starts over")
