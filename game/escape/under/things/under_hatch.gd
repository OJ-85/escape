class_name UnderHatch
extends UnderThing
## An `under_hatch` marker: the ladder at the far end, beyond the Line.


func _ready() -> void:
	show_sprite(&"sprite.world.link_ladder")
	var hold: float = Content.tuning(&"under").number("hatch.hold_seconds")
	var spot: Interactable = add_interactable(&"under.use.hatch", hold, 0.9, Vector2.ZERO)
	spot.interacted.connect(func(_actor: Node) -> void: system().get_out())
