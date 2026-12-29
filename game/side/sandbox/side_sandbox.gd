extends "res://game/worldgen/sandbox/region.gd"
## A region with its side stories. `docs/features/side.md` lists where each begins.


func _ready() -> void:
	super()
	add_child(SideSystem.new())
