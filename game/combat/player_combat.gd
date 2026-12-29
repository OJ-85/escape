extends Node2D
## Everything combat adds to the player. Saves the injuries that outlast a fight.

@onready var _body: CombatBody = $CombatBody
@onready var _wounds: CombatWounds = $CombatWounds


func save_state() -> Dictionary:
	return {"body": _body.save_state(), "wounds": _wounds.save_state()}


func load_state(state: Dictionary) -> void:
	_body.load_state(state["body"] as Dictionary)
	_wounds.load_state(state["wounds"] as Dictionary)
