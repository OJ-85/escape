class_name Interactor
extends Area2D
## Lets an actor use the best Interactable in reach. Needs a collision shape for the reach.

signal target_changed(target: Interactable)

const KEY: StringName = &"interactor"

## The player's interactor reads the `interact` action. Others call `use` themselves.
@export var player_controlled: bool = false

var target: Interactable = null
## Progress of a held interaction, from 0 to 1.
var hold_progress: float = 0.0


static func of(node: Node) -> Interactor:
	return Components.find(node, KEY) as Interactor


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	monitorable = false
	collision_layer = 0
	LevelBody.follow(self, _apply_level)


func _physics_process(delta: float) -> void:
	_set_target(_find_target())
	if not player_controlled or target == null:
		return
	if target.hold_seconds <= 0.0:
		if Input.is_action_just_pressed(&"interact"):
			use()
	elif Input.is_action_pressed(&"interact"):
		var before: float = hold_progress
		hold_progress = minf(hold_progress + delta / target.hold_seconds, 1.0)
		if before < 1.0 and hold_progress >= 1.0:
			use()
	else:
		hold_progress = 0.0


## Uses the current target. Returns false when there is none or it refuses.
func use() -> bool:
	return target != null and target.interact(Components.entity_of(self))


func _find_target() -> Interactable:
	var actor: Node = Components.entity_of(self)
	var best: Interactable = null
	for area: Area2D in get_overlapping_areas():
		var candidate: Interactable = area as Interactable
		if candidate == null or not candidate.can_interact(actor):
			continue
		if best == null or _is_better(candidate, best):
			best = candidate
	return best


func _is_better(a: Interactable, b: Interactable) -> bool:
	var is_nearer: bool = (
		global_position.distance_squared_to(a.global_position)
		< global_position.distance_squared_to(b.global_position)
	)
	var nearer: Interactable = a if is_nearer else b
	if a.rank == b.rank or nearer.blocks_way:
		return is_nearer
	return a.rank > b.rank


func _set_target(new_target: Interactable) -> void:
	# A freed target compares as different from null but must not be touched.
	var old: Interactable = target if is_instance_valid(target) else null
	target = new_target
	if old == new_target:
		return
	hold_progress = 0.0
	if old != null:
		old.set_focused(false)
	if new_target != null:
		new_target.set_focused(true)
	target_changed.emit(new_target)
	if player_controlled:
		Events.ui.interact_target_changed.emit(new_target)


func _apply_level(level: Layers.Level) -> void:
	collision_mask = Layers.bit(Layers.Category.INTERACTABLE, level)
