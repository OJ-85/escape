class_name ReplayStats
extends Node
## Counts what happens in a run. A part of ReplayService, so it goes on from region to region.

const INFECTED: StringName = &"infected"
const PEOPLE: StringName = &"people"
const CRAFTED: StringName = &"crafted"
const DENS: StringName = &"dens"
const QUESTS: StringName = &"quests"
const DEATHS: StringName = &"deaths"
## Not counted here: ProgressionSystem already knows which containers were opened.
const SEARCHED: StringName = &"searched"

var counts: Dictionary[StringName, int] = {}
var metres: float = 0.0
## False when the run began before the game kept count.
var is_whole: bool = false

var _until_step: float = 0.0
var _last_at: Vector2 = Vector2.INF


func _ready() -> void:
	Events.combat.entity_died.connect(_on_died)
	Events.items.crafted.connect(_on_crafted)
	Events.player.died.connect(func(_info: DamageInfo) -> void: _add(DEATHS))
	Events.progress.quest_changed.connect(_on_quest_changed)
	DenEvents.bus().den_cleared.connect(func(_den_id: StringName) -> void: _add(DENS))


func start(whole: bool) -> void:
	counts.clear()
	metres = 0.0
	is_whole = whole
	_last_at = Vector2.INF


func save_state() -> Dictionary:
	var saved: Dictionary = {}
	for what: StringName in counts:
		saved[String(what)] = counts[what]
	return {"counts": saved, "metres": metres, "whole": is_whole}


func load_state(state: Dictionary) -> void:
	start(state["whole"] as bool)
	metres = state["metres"] as float
	var saved: Dictionary = state["counts"]
	for what: String in saved:
		counts[StringName(what)] = int(saved[what] as float)


## Looks where the player is every now and then. Whoever is much farther away than anybody can
## run was carried there by a door, a den or a night's sleep.
func _physics_process(delta: float) -> void:
	_until_step -= delta
	if _until_step > 0.0:
		return
	var tuning: TuningTable = Content.tuning(&"replay")
	var every: float = tuning.number("distance.every_seconds")
	_until_step = every
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null or GameFlow.state != GameFlow.State.PLAYING:
		_last_at = Vector2.INF
		return
	if _last_at.is_finite():
		var step: float = Units.to_metres(_last_at.distance_to(player.global_position))
		if step <= tuning.number("distance.most_mps") * every:
			metres += step
	_last_at = player.global_position


func _add(what: StringName) -> void:
	counts[what] = counts.get(what, 0) + 1


func _on_died(entity: Node, info: DamageInfo) -> void:
	if SkillSources.is_foe(entity) and SkillSources.is_by_player(info):
		_add(INFECTED if entity is Infected else PEOPLE)


func _on_crafted(entity: Node, _stack: ItemStack) -> void:
	if entity.is_in_group(Groups.PLAYER):
		_add(CRAFTED)


func _on_quest_changed(_quest_id: StringName, state: StringName) -> void:
	if state == QuestLog.COMPLETED:
		_add(QUESTS)
