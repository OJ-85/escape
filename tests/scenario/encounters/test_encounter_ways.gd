extends ScenarioTest
## What an encounter puts on the road stands in nobody's way: the infected and people walk
## around it, also when it lies right between them and their goal.

const AWAY_M: float = 6.0
const NEAR_M: float = 2.0
const SECONDS: float = 25.0

var _director: EncounterDirector = null


## Goes where it is sent, whatever it hears or sees.
class Errand:
	extends InfectedBehaviour

	func think(_delta: float) -> void:
		pass

	func act(_delta: float) -> void:
		pass

	func hear(_noise: NoiseEvent, _loudness: float) -> void:
		pass


func test_walkers_get_around_what_lies_on_a_road_in_millrace() -> void:
	await _check_region("millrace")


func test_walkers_get_around_what_lies_on_a_road_in_brennock() -> void:
	await _check_region("brennock")


func test_walkers_get_around_what_lies_on_a_road_in_the_stacks() -> void:
	await _check_region("stacks")


func test_walkers_get_around_what_lies_on_a_road_in_the_buffer() -> void:
	await _check_region("buffer")


func _check_region(region: String) -> void:
	sandbox = Bot.load_sandbox("encounters")
	sandbox.set(&"region_id", StringName("region." + region))
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	_director = sandbox.get(&"director") as EncounterDirector
	_director.picker.next_at = INF
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true
	var defs: Array[EncounterDef] = _sized(region)
	assert_false(defs.is_empty(), "%s has something big on its roads" % region)
	for def: EncounterDef in defs:
		await _check(def)


## The encounters with something big. Millrace stands for what can happen anywhere.
func _sized(region: String) -> Array[EncounterDef]:
	var result: Array[EncounterDef] = []
	for each: ContentDef in Content.registry(EncounterPicker.KIND).all():
		var def: EncounterDef = each as EncounterDef
		var is_here: bool = StringName(region) in def.regions
		if is_here or (def.regions.is_empty() and region == "millrace"):
			if def.pieces.any(func(piece: Dictionary) -> bool: return piece.has("size")):
				result.append(def)
	return result


func _begin(def: EncounterDef) -> bool:
	for place: RegionPlace in (sandbox.get(&"plan") as RegionPlan).places:
		var from: Vector2i = place.cell + place.info().exits[0]
		sandbox.player.call(&"place", _director.ground().plan.cell_to_world(from), 1)
		if _director.begin(def):
			WorldStreamer.current(get_tree()).load_now(_director.stage.at)
			if not _director.stage.is_standing:
				_director.stage.raise()
			return true
	return false


## Straight across the narrow way of the thing, where a walker would run into its long side.
func _check(def: EncounterDef) -> void:
	assert_true(_begin(def), "%s finds room" % def.id)
	# Whoever came with it would fight the walkers.
	for group: StringName in [Groups.INFECTED, Groups.HUMAN]:
		for node: Node in get_tree().get_nodes_in_group(group):
			node.queue_free()
	await bot.navigation_settled()
	var thing: StaticBody2D = _big_thing()
	var middle: Vector2 = thing.global_position
	var across: Vector2 = Vector2.DOWN.rotated(thing.global_rotation) * Units.m(AWAY_M)
	var ends: Array[Vector2] = [_ground_at(middle + across), _ground_at(middle - across)]
	for from: Vector2 in ends:
		var to: Vector2 = ends[1] if from == ends[0] else ends[0]
		var husk: Infected = InfectedSystem.current(get_tree()).spawn(
			&"enemy.husk", from, Layers.Level.STREET
		)
		await bot.frames(2)
		husk.behaviour = Errand.new()
		husk.behaviour.setup(husk)
		husk.mover.go_to(to, 1.5)
		await _arrives(husk, to, "%s: a husk" % def.id)
		var person: Npc = Npc.create(&"npc.encounters.nobody")
		sandbox.world.spawn(person, from, Layers.Level.STREET)
		await bot.frames(2)
		person.go_to(to)
		await _arrives(person, to, "%s: a person" % def.id)
	var closed: float = _way_m(ends)
	_director.clear()
	await bot.navigation_settled()
	assert_lt(_way_m(ends), closed, "%s: the ground is free again" % def.id)


func _big_thing() -> StaticBody2D:
	for node: Node in sandbox.find_children("*", "StaticBody2D", true, false):
		if node.get_parent() in _director.stage._nodes:
			return node as StaticBody2D
	return null


func _arrives(walker: Node2D, to: Vector2, who: String) -> void:
	var is_there: bool = await bot.wait_until(
		func() -> bool: return walker.global_position.distance_to(to) < Units.m(NEAR_M), SECONDS
	)
	var left: float = Units.to_metres(walker.global_position.distance_to(to))
	assert_true(is_there, "%s ends %.1f m short" % [who, left])
	walker.queue_free()
	await bot.frames(1)


func _ground_at(point: Vector2) -> Vector2:
	return NavigationServer2D.map_get_closest_point(sandbox.get_world_2d().navigation_map, point)


func _way_m(ends: Array[Vector2]) -> float:
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		sandbox.get_world_2d().navigation_map,
		ends[0],
		ends[1],
		true,
		Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.STREET)
	)
	var result: float = 0.0
	for index: int in range(1, path.size()):
		result += path[index - 1].distance_to(path[index])
	return Units.to_metres(result)
