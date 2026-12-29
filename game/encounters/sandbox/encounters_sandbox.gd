extends "res://game/worldgen/sandbox/region.gd"
## A region with encounters. `encounter <id>` in the console sets one up ahead of the player.

var director: EncounterDirector = EncounterDirector.new()


func _ready() -> void:
	super()
	director.fill = fill
	add_child(director)
