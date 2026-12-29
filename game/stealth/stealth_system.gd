class_name StealthSystem
extends Node
## Gives every infected and human enemy the rules of stealth, and passes on what they hear.
## A world system. See docs/features/stealth.md.

const GROUP: StringName = &"stealth_system"

var _tuning: TuningTable = Content.tuning(&"stealth")
var _watchers: Dictionary[int, StealthWatcher] = {}


static func current(tree: SceneTree) -> StealthSystem:
	return tree.get_first_node_in_group(GROUP) as StealthSystem


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.senses.noise_emitted.connect(_on_noise)


func _exit_tree() -> void:
	Events.senses.noise_emitted.disconnect(_on_noise)


func _ready() -> void:
	# Before the creatures think, so that a new one never does so without the rules.
	process_physics_priority = -10


func watchers() -> Array[StealthWatcher]:
	return _watchers.values()


## Whether something hunts within a distance of a place, on the same level.
func is_hunted(at: Vector2, level: Layers.Level, within_m: float) -> bool:
	for watcher: StealthWatcher in watchers():
		if not is_instance_valid(watcher.body) or not watcher.is_active():
			continue
		var is_near: bool = watcher.body.global_position.distance_to(at) <= Units.m(within_m)
		if is_near and LevelBody.level_of(watcher.body) == level:
			if watcher.mood() == StealthWatcher.Mood.HUNTING:
				return true
	return false


## Null for creatures that take no part, and for those created in this very frame.
func watcher_of(creature: Node) -> StealthWatcher:
	return _watchers.get(creature.get_instance_id()) as StealthWatcher


func _physics_process(delta: float) -> void:
	for id: int in _watchers.keys():
		if not is_instance_id_valid(id):
			_watchers.erase(id)
	for group: StringName in [Groups.INFECTED, Groups.HUMAN]:
		for creature: Node in get_tree().get_nodes_in_group(group):
			var id: int = creature.get_instance_id()
			if not _watchers.has(id) and StealthWatcher.can_watch(creature):
				_watchers[id] = StealthWatcher.new(creature as Node2D)
	for watcher: StealthWatcher in _watchers.values():
		if watcher.is_active():
			watcher.advance(delta)


func _on_noise(noise: NoiseEvent) -> void:
	var is_player: bool = (
		is_instance_valid(noise.source) and noise.source.is_in_group(Groups.PLAYER)
	)
	var lure: float = _tuning.table("distraction.noises").get(String(noise.id), 0.0)
	if not is_player and lure <= 0.0:
		return
	for id: int in _watchers:
		if not is_instance_id_valid(id) or not _watchers[id].is_active():
			continue
		if is_player:
			_watchers[id].hear_player(noise)
		else:
			_watchers[id].distract(noise, lure)
