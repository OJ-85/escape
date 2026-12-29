class_name RegionCrossing
extends Node2D
## A `crossing` marker of a map: the way to another region, once a story gate has opened it.

const CLOSED: String = "worldgen.crossing.closed"

var _id: StringName = &""

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	_id = StringName(marker.text("id"))


func _ready() -> void:
	_interactable.hold_seconds = Content.tuning(&"worldgen").number("crossing.hold_seconds")
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	var service: RegionService = RegionService.current()
	if service.is_open(_id):
		service.travel(_id)
		return
	var entry: Dictionary = {}
	if service.region_id != &"":
		entry = RegionDef.find(service.region_id).crossing(_id)
	Events.ui.toast_requested.emit(StringName(entry.get("closed_key", CLOSED) as String), {})
