extends GutTest
## What the mutations of the two later states do, on the real player.

var _player: PlayerController = null
var _viral: ViralLoad = null
var _health: HealthComponent = null


func before_each() -> void:
	Services.save.reset()
	Rng.seed_run(1)
	GameClock.set_time(1, 12.0)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate()
	add_child_autofree(_player)
	_viral = ViralLoad.of(_player)
	_health = HealthComponent.of(_player)


func after_each() -> void:
	Services.save.reset()
	GameClock.reset()


func _reach(state: StringName) -> void:
	var from: float = ViralLoad.tuning().number("states.%s.from" % state)
	MeterComponent.of(_player, MeterComponent.VIRAL_LOAD).value = from + 1.0
	_viral.refresh()


func _mutate(mutation: String) -> void:
	_viral.choose(ViralMutationDef.find(StringName("mutation." + mutation)))
	_viral.refresh()


func _infected() -> Infected:
	var husk: Infected = (load("res://game/infected/infected.tscn") as PackedScene).instantiate()
	(husk.get_node("Saveable") as Saveable).save_id = &"test.husk"
	add_child_autofree(husk)
	return husk


func test_three_choices_at_each_of_three_states() -> void:
	assert_eq(Content.registry(ViralMutationDef.KIND).size(), 9)
	for state: StringName in [ViralLoad.ATTUNED, ViralLoad.KIN, ViralLoad.TURNING]:
		assert_eq(ViralMutationDef.offered_by(state).size(), 3, String(state))


func test_shaded_eyes_end_the_glare() -> void:
	_reach(ViralLoad.KIN)
	assert_gt(_viral.effect(&"glare"), 0.0)
	_mutate("shaded_eyes")
	assert_almost_eq(_viral.effect(&"glare"), 0.0, 0.001)
	LightSensor.of(_player).set_light(1.0, 0.0)
	_player.add_to_group(Groups.PLAYER)
	var screen: ViralScreen = ViralScreen.new()
	add_child_autofree(screen)
	assert_almost_eq(screen.strength(&"glare"), 0.0, 0.001, "nor is it drawn")
	_viral.mutations.clear()
	screen.snap()
	assert_gt(screen.strength(&"glare"), 0.0)


func test_one_of_them_is_forgiven_sooner() -> void:
	_reach(ViralLoad.KIN)
	var seconds: float = ViralLoad.tuning().number("unnoticed.provoked_seconds")
	var husk: Infected = _infected()
	var blow: DamageInfo = DamageInfo.create(1.0, DamageInfo.BLUNT, _player, &"player")
	for forgiving: bool in [false, true]:
		if forgiving:
			_mutate("one_of_them")
		Events.combat.entity_damaged.emit(husk, blow)
		assert_true(_viral.body.is_provoked(husk))
		_viral.body._physics_process(seconds * 0.5)
		assert_eq(_viral.body.is_provoked(husk), not forgiving)
		_viral.body._physics_process(seconds)


func test_red_hunger_feeds_on_infected_only() -> void:
	_reach(ViralLoad.KIN)
	_mutate("red_hunger")
	_health.health = 50.0
	var blow: DamageInfo = DamageInfo.create(1.0, DamageInfo.BLUNT, _player, &"player")
	Events.combat.entity_died.emit(_infected(), blow)
	assert_almost_eq(_health.health, 55.0, 0.01)
	Events.combat.entity_died.emit(autofree(Node2D.new()) as Node, blow)
	assert_almost_eq(_health.health, 55.0, 0.01)


func test_ash_skin_does_not_burn() -> void:
	_reach(ViralLoad.TURNING)
	_mutate("ash_skin")
	LightSensor.of(_player).set_light(1.0, 0.0)
	var before: float = _health.health
	for _tick: int in 20:
		_viral.body._physics_process(3.0)
	assert_eq(_health.health, before)


func test_pale_carapace_returns_the_lost_health() -> void:
	_reach(ViralLoad.TURNING)
	assert_lt(_health.max_health, 80.0)
	_mutate("pale_carapace")
	assert_almost_eq(_health.max_health, 100.0, 0.1)
	_reach(ViralLoad.CLEAN)
	assert_almost_eq(_health.max_health, 100.0, 0.1)


func test_rending_hands_hit_harder() -> void:
	_reach(ViralLoad.TURNING)
	var melee: MeleeAttacker = MeleeAttacker.of(_player)
	melee.move_started.emit(MeleeMoveset.LIGHT)
	var before: float = melee.moveset.damage_scale
	_mutate("rending_hands")
	melee.move_started.emit(MeleeMoveset.LIGHT)
	assert_almost_eq(melee.moveset.damage_scale, before * 1.3, 0.001)
