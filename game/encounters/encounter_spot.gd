class_name EncounterSpot
extends Node2D
## Something in an encounter that the player can look into: a car boot, a bag, a grave. It opens
## a conversation without a partner, or only tells that it was used when it has none.

signal used

const SCENE: String = "res://game/encounters/encounter_spot.tscn"

var dialogue: StringName = &""
var prompt_key: StringName = &"core.interact"
var hold_seconds: float = 0.0
## Whether there is still something to decide here.
var is_wanted: Callable = Callable()

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.prompt_key = prompt_key
	_interactable.hold_seconds = hold_seconds
	_interactable.condition = func(_actor: Node) -> bool: return is_wanted.call()
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	if dialogue != &"":
		DialogueStage.current(get_tree()).open(dialogue)
	used.emit()
