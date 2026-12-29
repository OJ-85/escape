extends QuestObjective
## Use a place that the map marks.


func begin() -> void:
	StoryEvents.bus().place_used.connect(_on_place_used)


func end() -> void:
	StoryEvents.bus().place_used.disconnect(_on_place_used)


func wants_place(place_id: StringName) -> bool:
	return place_id == text("place") and count < needed


func _on_place_used(place_id: StringName, _actor: Node) -> void:
	if place_id == text("place"):
		add()
