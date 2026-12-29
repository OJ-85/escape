class_name SimModel
extends RefCounted
## One thing that a simulation plays and measures every day. A feature adds its own as
## tests/scenario/<feature>/sim_<name>.gd. See docs/features/simulation.md.

var simulation: Simulation = null


## Called once, when the world is open.
func begin() -> void:
	pass


## Called at every full hour of the game clock. May play the game with `simulation.bot`.
## The clock stands still meanwhile.
func on_hour(_hour: int) -> void:
	pass


## Called at the end of a day, just before dawn. The result fills the columns of that day.
func end_day() -> Dictionary[String, Variant]:
	return {}
