class_name PaperLine
extends RefCounted
## The line in front of the blood test: who is ahead, whose turn it is, and whether the player
## keeps their place. Counts time only. PaperCheckpoint moves the people.

## Somebody is called to the test, or the player when `who` is empty.
signal called(who: StringName)

## The first is next.
var ahead: Array[StringName] = []
var has_joined: bool = false
var is_player_called: bool = false
## Whether the tent is occupied.
var is_busy: bool = false

var _wait: float = 0.0


func _init(people: Array[StringName]) -> void:
	ahead = people


## The number of the player's place. 0 is the front.
func place() -> int:
	return ahead.size()


func is_out_of_place(in_place: bool) -> bool:
	return has_joined and not is_player_called and not in_place


## The line moves only while the player stands in it.
func advance(seconds: float, in_place: bool) -> void:
	if is_player_called or not in_place:
		return
	has_joined = true
	if is_busy:
		return
	_wait += seconds
	if _wait < Content.tuning(&"paper").number("line.call_seconds"):
		return
	_wait = 0.0
	if ahead.is_empty():
		is_player_called = true
		called.emit(&"")
	else:
		is_busy = true
		called.emit(ahead.pop_front())
