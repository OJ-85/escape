class_name InfectedSystem
extends Node
## Runs every infected in the world: spawns them, passes on noises, and spends less time on
## those far from the player. Created with the world through the `world_systems` slot.

## FULL moves every frame and avoids others. REDUCED moves every few frames. MINIMAL glides
## along its path twice a second.
enum Detail { FULL, REDUCED, MINIMAL }

const GROUP: StringName = &"infected_system"
const CORPSES: StringName = &"infected_corpses"

## From 0 at night to 1 by day. Dawn and dusk blend.
var sunlight: float = 0.0
## Each is called with (infected: Infected, target: Node2D) and returns false to leave the
## target alone.
var target_rules: Array[Callable] = []
## Those of the map that followed the player out of their part of it, by instance ID, with
## their markers.
var strays: Dictionary[int, MapMarker] = {}

var _tuning: TuningTable = Content.tuning(&"infected")
var _targets: Array[Node2D] = []
var _frame: int = 0
var _next_offset: int = 0
var _intervals: Array[float] = []
var _until_tidy: float = 0.0


static func current(tree: SceneTree) -> InfectedSystem:
	return tree.get_first_node_in_group(GROUP) as InfectedSystem


static func sunlight_at(phase: StringName, progress: float) -> float:
	match phase:
		GameClock.DAWN:
			return progress
		GameClock.DAY:
			return 1.0
		GameClock.DUSK:
			return 1.0 - progress
	return 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.senses.noise_emitted.connect(_on_noise)
	_refresh()


func _exit_tree() -> void:
	Events.senses.noise_emitted.disconnect(_on_noise)


## Adds an infected to the world. One placed by a map passes the ID the map gave it. Without
## an ID it counts as created in play, and loading a save creates it again.
func spawn(
	enemy_id: StringName,
	at: Vector2,
	level: Layers.Level,
	save_id: StringName = &"",
	dormant: bool = false
) -> Infected:
	var def: EnemyDef = Content.enemies.get_def(enemy_id) as EnemyDef
	if def == null:
		return null
	var infected: Infected = (load(def.scene) as PackedScene).instantiate() as Infected
	infected.def_id = enemy_id
	infected.start_dormant = dormant
	infected.system = self
	var saveable: Saveable = infected.get_node("Saveable") as Saveable
	saveable.save_id = save_id
	if save_id == &"":
		saveable.save_id = Saveable.make_id("infected")
		saveable.respawn_scene = def.scene
	(get_parent() as WorldRoot).spawn(infected, at, level)
	return infected


## Everything they hunt, refreshed every physics frame. Whoever asks earlier in a frame than that
## must not get somebody who has left since.
func targets() -> Array[Node2D]:
	for index: int in range(_targets.size() - 1, -1, -1):
		if not is_instance_valid(_targets[index]):
			_targets.remove_at(index)
	return _targets


func may_target(infected: Infected, target: Node2D) -> bool:
	for rule: Callable in target_rules:
		if not rule.call(infected, target) as bool:
			return false
	return true


func think_interval(detail: Detail) -> float:
	return _intervals[detail]


func _physics_process(delta: float) -> void:
	_frame += 1
	_refresh()
	_until_tidy -= delta
	if _until_tidy <= 0.0:
		_until_tidy = _tuning.number("strays.check_seconds")
		_put_strays_away()
	var periods: Array[int] = [
		1, _tuning.integer("detail.reduced_frames"), _tuning.integer("detail.minimal_frames")
	]
	var check_frames: int = maxi(roundi(_tuning.number("detail.check_seconds") / delta), 1)
	for group: StringName in [Groups.INFECTED, CORPSES]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var infected: Infected = node as Infected
			if infected == null or infected.is_queued_for_deletion():
				continue
			infected.system = self
			infected.pending_seconds += delta
			if infected.turn_offset < 0:
				# Consecutive numbers spread the work evenly over the frames.
				infected.turn_offset = _next_offset
				_next_offset += 1
			var turn: int = _frame + infected.turn_offset
			if turn % check_frames == 0:
				infected.detail = _detail_for(infected)
			if turn % periods[infected.detail] == 0:
				infected.advance(infected.pending_seconds)
				infected.pending_seconds = 0.0


## They go back into the save, at home, once the player has moved on. Without this a walk through
## a region gathers up everybody in it.
func _put_strays_away() -> void:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	for id: int in strays.keys():
		var infected: Infected = instance_from_id(id) as Infected
		if infected == null or infected.state == Infected.State.DEAD:
			strays.erase(id)
			continue
		if player == null or infected.is_queued_for_deletion():
			continue
		var distance: float = infected.global_position.distance_to(player.global_position)
		if distance < Units.m(_tuning.number("strays.put_away_m")):
			continue
		var marker: MapMarker = strays[id]
		if marker.level == LevelBody.level_of(infected) and is_instance_valid(marker.location):
			infected.global_position = marker.global_position()
			infected.home = infected.global_position
		strays.erase(id)
		infected.queue_free()


func _refresh() -> void:
	sunlight = sunlight_at(GameClock.phase(), GameClock.phase_progress())
	_intervals = [
		_tuning.number("think_seconds.full"),
		_tuning.number("think_seconds.reduced"),
		_tuning.number("think_seconds.minimal")
	]
	_targets.clear()
	for group: StringName in [Groups.PLAYER, Groups.HUMAN]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if node is Node2D and node.is_in_group(Groups.ENTITY):
				_targets.append(node as Node2D)


## By distance to the player. A margin keeps one at the border from switching back and forth.
func _detail_for(infected: Infected) -> Detail:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return Detail.FULL
	var distance: float = Units.to_metres(
		infected.global_position.distance_to(player.global_position)
	)
	var margin: float = _tuning.number("detail.margin_m")
	var full: float = _tuning.number("detail.full_m")
	var reduced: float = _tuning.number("detail.reduced_m")
	if distance <= full + (margin if infected.detail == Detail.FULL else 0.0):
		return Detail.FULL
	if distance <= reduced + (margin if infected.detail != Detail.MINIMAL else 0.0):
		return Detail.REDUCED
	return Detail.MINIMAL


func _on_noise(noise: NoiseEvent) -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		# One that has not had its first step yet has no system and hears nothing.
		if infected != null and infected.system != null:
			infected.hear(noise)
