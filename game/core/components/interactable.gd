class_name Interactable
extends Area2D
## Something an actor can use: a door, a container, a bed, a person.

signal interacted(actor: Node)
## The player's focus arrived or left, for highlights.
signal focus_changed(focused: bool)

@export var prompt_key: StringName = &"core.interact"
## Seconds the interact action must be held. Zero means a tap.
@export var hold_seconds: float = 0.0
## The highest rank in reach wins; distance decides between equals.
@export var rank: int = 0
@export var enabled: bool = true
## Something shut that stops whoever walks, such as a door. Rank does not count against it for
## things that are farther away, or a switch beside a door would keep the door shut.
@export var blocks_way: bool = false

## Optional `func(actor: Node) -> bool` for conditions such as "the door is locked".
var condition: Callable = Callable()


func _ready() -> void:
	monitoring = false
	collision_mask = 0
	LevelBody.follow(self, _apply_level)


func can_interact(actor: Node) -> bool:
	return enabled and (not condition.is_valid() or condition.call(actor) as bool)


## Called by the Interactor.
func set_focused(focused: bool) -> void:
	focus_changed.emit(focused)


func interact(actor: Node) -> bool:
	if not can_interact(actor):
		return false
	interacted.emit(actor)
	return true


func _apply_level(level: Layers.Level) -> void:
	collision_layer = Layers.bit(Layers.Category.INTERACTABLE, level)
