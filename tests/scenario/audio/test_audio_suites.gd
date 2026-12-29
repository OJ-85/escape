extends ScenarioTest
## Which suite plays: the region's, a boss's, a den's or the one a set piece holds.


class Hunter:
	extends Node2D

	var def: EnemyDef = null


func _music() -> AudioMusic:
	return (Services.audio as AudioSystem).music


func _hunter(enemy: StringName) -> Hunter:
	var hunter: Hunter = Hunter.new()
	hunter.def = Content.enemies.get_def(enemy) as EnemyDef
	var health: HealthComponent = HealthComponent.new()
	health.max_health = 100.0
	hunter.add_to_group(Groups.ENTITY)
	hunter.add_child(health)
	sandbox.world.add_child(hunter)
	return hunter


func after_each() -> void:
	RegionService.current().region_id = &""


func test_a_region_has_its_own_music() -> void:
	RegionService.current().region_id = &"region.stacks"
	await open_sandbox("audio/yard")
	assert_eq(_music().suite, &"music.stacks")
	RegionService.current().region_id = &"region.nowhere"
	await seconds(0.4)
	assert_eq(_music().suite, AudioWorld.DEFAULT_SUITE)


func test_a_boss_brings_its_music_and_takes_it_along() -> void:
	await open_sandbox("audio/yard")
	Events.senses.player_noticed.emit(_hunter(&"enemy.husk"))
	await seconds(0.4)
	assert_eq(_music().suite, AudioWorld.DEFAULT_SUITE, "a husk is not a boss")
	var boss: Hunter = _hunter(&"enemy.gavel")
	Events.senses.player_noticed.emit(boss)
	await seconds(0.4)
	assert_eq(_music().suite, &"music.gavel")
	assert_eq(_music().wanted(&"chase"), 1.0)
	assert_eq(_music().wanted(&"siege"), 0.0)
	HealthComponent.of(boss).health = 40.0
	await seconds(0.4)
	assert_eq(_music().wanted(&"siege"), 1.0, "fury below half its health")
	Events.combat.entity_died.emit(boss, DamageInfo.new())
	await seconds(0.4)
	assert_eq(_music().suite, AudioWorld.DEFAULT_SUITE)
	assert_eq(_music().wanted(&"chase"), 1.0, "the husk is still there")


func test_a_set_piece_holds_the_music() -> void:
	await open_sandbox("audio/yard")
	var world: AudioWorld = AudioWorld.current(get_tree())
	world.hold_music(&"music.way_out", {&"tension": 1.0})
	await seconds(0.4)
	assert_eq(_music().suite, &"music.way_out")
	assert_eq(_music().wanted(&"tension"), 1.0)
	assert_eq(_music().wanted(&"explore"), 0.0)
	world.let_go_music()
	assert_eq(_music().suite, AudioWorld.DEFAULT_SUITE)
	assert_gt(_music().wanted(&"explore"), 0.0)
