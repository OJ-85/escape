extends QuestObjective
## Live to see a number of dawns.


func begin() -> void:
	Events.world.day_started.connect(_on_day_started)


func end() -> void:
	Events.world.day_started.disconnect(_on_day_started)


func _on_day_started(_day: int) -> void:
	add()
