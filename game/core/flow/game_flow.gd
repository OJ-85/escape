extends Node
## Autoload `GameFlow`: which part of the application is active. Owns SceneTree.paused.

enum State { BOOT, MENU, LOADING, PLAYING, PAUSED, ENDING }

const STATE_NAMES: Array[StringName] = [
	&"boot", &"menu", &"loading", &"playing", &"paused", &"ending"
]
const ALLOWED: Dictionary[State, Array] = {
	State.BOOT: [State.MENU, State.LOADING, State.PLAYING],
	State.MENU: [State.LOADING],
	State.LOADING: [State.PLAYING, State.MENU],
	State.PLAYING: [State.PAUSED, State.ENDING, State.LOADING, State.MENU],
	State.PAUSED: [State.PLAYING, State.LOADING, State.MENU],
	State.ENDING: [State.MENU],
}

var state: State = State.BOOT


func can_change_to(new_state: State) -> bool:
	return new_state in ALLOWED[state]


## Returns false, with an error, when the move is not allowed from the current state.
func change_to(new_state: State) -> bool:
	if not can_change_to(new_state):
		push_error("Flow cannot go from %s to %s" % [STATE_NAMES[state], STATE_NAMES[new_state]])
		return false
	var old_state: State = state
	state = new_state
	get_tree().paused = new_state == State.PAUSED
	Events.app.flow_changed.emit(STATE_NAMES[old_state], STATE_NAMES[new_state])
	return true


## Puts tests and sandboxes straight into a state.
func force(new_state: State) -> void:
	state = new_state
	get_tree().paused = new_state == State.PAUSED
