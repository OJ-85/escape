extends ScenarioTest
## Infected of the map that followed the player out of their part of it.

const HOME: Vector2i = Vector2i(20, 20)

var _spawn: InfectedSpawn = null
var _marker: MapMarker = null


## One that hunts next to the player when its home is dropped from play.
func _open() -> Infected:
	await open_sandbox("director/town")
	var place: MapLocation = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	_marker = MapMarker.new()
	_marker.type = &"spawn"
	_marker.props = {"enemy": "enemy.husk"}
	_marker.location = place
	_marker.cell = HOME
	_marker.save_id = &"test.stray"
	_marker.level = LevelBody.level_of(sandbox.player)
	_enter_home()
	await seconds(0.2)
	var husk: Infected = _husk()
	husk.global_position = sandbox.player.global_position + Vector2(200, 0)
	await seconds(0.2)
	_spawn.free()
	return husk


func _enter_home() -> void:
	_spawn = InfectedSpawn.new()
	_spawn.map_setup(_marker)
	sandbox.world.add_child(_spawn)


func _husk() -> Infected:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).save_id() == _marker.save_id and not node.is_queued_for_deletion():
			return node as Infected
	return null


func test_one_near_the_player_stays_in_play() -> void:
	await _open()
	await seconds(2.5)
	assert_not_null(_husk())


func test_one_left_behind_goes_home_and_keeps_its_wounds() -> void:
	var husk: Infected = await _open()
	HealthComponent.of(husk).apply_damage(DamageInfo.create(10.0, DamageInfo.FALL))
	var health: float = HealthComponent.of(husk).health
	husk.global_position = sandbox.player.global_position + Vector2(Units.m(60.0), 0)
	await seconds(2.5)
	assert_null(_husk(), "nobody out of reach costs time")
	_enter_home()
	await seconds(0.2)
	husk = _husk()
	assert_not_null(husk)
	assert_almost_eq(HealthComponent.of(husk).health, health, 0.1)
	assert_lt(husk.global_position.distance_to(_marker.global_position()), Units.m(4.0))


func test_one_that_its_home_takes_back_is_no_stray() -> void:
	var husk: Infected = await _open()
	assert_eq(husk.system.strays.size(), 1)
	_enter_home()
	assert_eq(husk.system.strays.size(), 0)
