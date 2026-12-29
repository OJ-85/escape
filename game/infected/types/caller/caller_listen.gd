class_name CallerListen
extends Node2D
## The place a step inside a door from where the player can listen to who is outside. Closer to
## the door the door itself comes first. It is there only while somebody knocks.

signal listened

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(func(_actor: Node) -> void: listened.emit())
