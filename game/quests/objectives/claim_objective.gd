extends QuestObjective
## Claim a hideout: one by name, or any.


func begin() -> void:
	Events.hideout.claimed.connect(_on_claimed)


func end() -> void:
	Events.hideout.claimed.disconnect(_on_claimed)


func _on_claimed(hideout_id: StringName) -> void:
	if not data.has("hideout") or hideout_id == text("hideout"):
		add()
