extends GutTest
## Strikes of the player and the infected stop at walls and closed doors, but damage the door.

const STREET: Layers.Level = Layers.Level.STREET
const TARGET_AT: Vector2 = Vector2(26, 0)
const BETWEEN: Vector2 = Vector2(13, 0)

var _world: WorldRoot = null


func before_each() -> void:
	Services.save.reset()
	_world = WorldRoot.new()
	add_child_autofree(_world)
	InfectedSystem.current(get_tree()).set_physics_process(false)


func _spawn_infected() -> Infected:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	return system.spawn(&"enemy.husk", Vector2.ZERO, STREET)


func _spawn_target(team: StringName) -> HealthComponent:
	var target: CombatFixture.Mover = CombatFixture.fighter(team)
	_world.spawn(target, TARGET_AT, STREET)
	return HealthComponent.of(target)


func _spawn_wall() -> void:
	var scene: PackedScene = load("res://game/core/sandbox/wall.tscn")
	var wall: SandboxWall = scene.instantiate() as SandboxWall
	wall.size = Vector2(4, 100)
	_world.spawn(wall, BETWEEN, STREET)


## Upright, so that it bars the way along the x axis.
func _spawn_door() -> MapDoor:
	var scene: PackedScene = load("res://game/world/things/map_door.tscn")
	var door: MapDoor = scene.instantiate() as MapDoor
	(door.get_node("Saveable") as Saveable).save_id = &"test.combat.door"
	door.rotation = PI / 2.0
	_world.spawn(door, BETWEEN, STREET)
	return door


func _strike(infected: Infected) -> void:
	await wait_physics_frames(3)
	infected.strike()
	await wait_physics_frames(6)
	infected.end_strike()
	await wait_physics_frames(2)


func test_an_infected_strike_lands_in_the_open() -> void:
	var infected: Infected = _spawn_infected()
	var target: HealthComponent = _spawn_target(&"player")
	await _strike(infected)
	assert_lt(target.health, target.max_health)


func test_an_infected_strike_stops_at_a_wall() -> void:
	var infected: Infected = _spawn_infected()
	var target: HealthComponent = _spawn_target(&"player")
	_spawn_wall()
	await _strike(infected)
	assert_eq(target.health, target.max_health)


func test_an_infected_strike_hits_a_closed_door_and_not_who_is_behind_it() -> void:
	var infected: Infected = _spawn_infected()
	var target: HealthComponent = _spawn_target(&"player")
	var door: MapDoor = _spawn_door()
	var door_health: HealthComponent = HealthComponent.of(door)
	await _strike(infected)
	assert_eq(target.health, target.max_health)
	assert_lt(door_health.health, door_health.max_health, "it can still beat the door down")
	door.break_down()
	await _strike(infected)
	assert_lt(target.health, target.max_health, "a broken door protects nobody")


func test_a_melee_swing_hits_a_closed_door_and_not_who_is_behind_it() -> void:
	var attacker: CombatFixture.Mover = CombatFixture.fighter(&"player")
	_world.spawn(attacker, Vector2.ZERO, STREET)
	var target: HealthComponent = _spawn_target(&"infected")
	var door_health: HealthComponent = HealthComponent.of(_spawn_door())
	await wait_physics_frames(3)
	MeleeAttacker.of(attacker).attack_light()
	await wait_physics_frames(40)
	assert_eq(target.health, target.max_health)
	assert_lt(door_health.health, door_health.max_health)
