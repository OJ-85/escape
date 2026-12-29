class_name InfectedTypeRig
extends ArtRig
## A rig with the growths that give a type its outline. Every InfectedGrowth below it in the
## scene is fixed to the torso.


func _ready() -> void:
	super()
	var torso: Node2D = socket(TORSO)
	for growth: Node in find_children("*", "InfectedGrowth", false, false):
		growth.reparent(torso)


func _apply_level(level: Layers.Level) -> void:
	super(level)
	for growth: Node in find_children("*", "InfectedGrowth", true, false):
		(growth as CanvasItem).light_mask = Layers.light_bit(level)
