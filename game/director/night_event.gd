class_name NightEvent
extends RefCounted
## One night event while it happens. Extend it, name the script in content/night_events, and
## call `end` when it is over.

var def: NightEventDef = null
var director: NightDirector = null
var is_over: bool = false


## Starts it. Returns false when it cannot happen here and now, and it is tried again later.
func begin() -> bool:
	return true


func tick(_delta: float) -> void:
	pass


## Undoes what must not outlast the event. Also called when the night ends early.
func finish() -> void:
	pass


func end() -> void:
	is_over = true
