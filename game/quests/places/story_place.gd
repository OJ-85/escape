class_name StoryPlace
extends Node2D
## A named place that quests and schedules refer to. On a map it is a legend entry
## `marker id=<place> use=<text key> hold=<seconds>`. It can be used only while an objective
## of the type `interact` waits for it.

const GROUP: StringName = &"story_places"

@export var place_id: StringName = &""
@export var prompt_key: StringName = &"core.interact"
@export var hold_seconds: float = 0.0

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	place_id = StringName(marker.text("id"))
	prompt_key = StringName(marker.text("use", prompt_key))
	hold_seconds = marker.text("hold", "0").to_float()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_interactable.prompt_key = prompt_key
	_interactable.hold_seconds = hold_seconds
	_interactable.condition = _is_wanted
	_interactable.interacted.connect(_on_interacted)


func _is_wanted(_actor: Node) -> bool:
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests != null and quests.wants_place(place_id)


func _on_interacted(actor: Node) -> void:
	StoryEvents.bus().place_used.emit(place_id, actor)
