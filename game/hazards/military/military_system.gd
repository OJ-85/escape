class_name MilitarySystem
extends Node
## The power of the Authority's posts. A fuse box feeds every turret and searchlight of its
## location. Cut, they stay dark until crews put it right at dawn. Drones have batteries.
## A world system, saved as the section `military`.

signal power_changed(location_id: StringName, is_live: bool)

const GROUP: StringName = &"military_system"
const SECTION: StringName = &"military"
const CHECK_SECONDS: float = 0.25
const BLASTS_KEPT: int = 32

var mines_disarmed: int = 0
## Where mines went off lately, for whoever cares what set them off, such as Gavel.
var blasts: PackedVector2Array = []

var _cut: Dictionary[StringName, bool] = {}
var _until_check: float = 0.0


static func current(tree: SceneTree) -> MilitarySystem:
	return tree.get_first_node_in_group(GROUP) as MilitarySystem


static func note_blast(tree: SceneTree, mine: MilitaryMine) -> void:
	var system: MilitarySystem = current(tree)
	if system == null:
		return
	system.blasts.append(mine.global_position)
	if system.blasts.size() > BLASTS_KEPT:
		system.blasts.remove_at(0)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Events.world.day_started.connect(func(_day: int) -> void: restore_all())
	Services.save.register_section(SECTION, save_state, load_state)


func is_live(location_id: StringName) -> bool:
	return not _cut.has(location_id)


func cut(location_id: StringName) -> void:
	if not is_live(location_id):
		return
	_cut[location_id] = true
	_apply()
	power_changed.emit(location_id, false)


func restore_all() -> void:
	var places: Array[StringName] = _cut.keys()
	_cut.clear()
	for location_id: StringName in places:
		for sentry: HumanSentry in _sentries_of(location_id):
			sentry.is_powered = true
		power_changed.emit(location_id, true)


## Machines come and go with their part of the map, so they are looked at now and then.
func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = CHECK_SECONDS
		_apply()


func _apply() -> void:
	for location_id: StringName in _cut:
		for sentry: HumanSentry in _sentries_of(location_id):
			sentry.is_powered = false


func _sentries_of(location_id: StringName) -> Array[HumanSentry]:
	var result: Array[HumanSentry] = []
	var prefix: String = String(location_id).trim_prefix(MapMarker.LOCATION_PREFIX) + "."
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		var sentry: HumanSentry = node as HumanSentry
		if sentry == null or sentry.health.is_dead():
			continue
		if String(sentry.saveable.save_id).begins_with(prefix):
			result.append(sentry)
	return result


func save_state() -> Dictionary:
	return {
		"cut": _cut.keys().map(func(id: StringName) -> String: return id), "mines": mines_disarmed
	}


func load_state(state: Dictionary) -> void:
	_cut.clear()
	for id: String in state.get("cut", []):
		_cut[StringName(id)] = true
	mines_disarmed = int(state.get("mines", 0.0) as float)
