extends QuestObjective
## Open the escape board in a hideout.


func begin() -> void:
	EscapeEvents.bus().board_opened.connect(_on_board_opened)


func end() -> void:
	EscapeEvents.bus().board_opened.disconnect(_on_board_opened)


func _on_board_opened() -> void:
	add()
