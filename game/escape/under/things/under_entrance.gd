class_name UnderEntrance
extends UnderThing
## The drift hatch in front of the pithead, which leads into the gallery. It can be used while
## the last step of the route runs.


func _ready() -> void:
	show_sprite(&"sprite.world.link_hatch")
	lie_flat()
	var hold: float = Content.tuning(&"under").number("hatch.hold_seconds")
	var spot: Interactable = add_interactable(&"under.use.down", hold, 0.8, Vector2.ZERO)
	spot.condition = func(_actor: Node) -> bool: return system().is_underway()
	# The actor changes its place in the tree, which its Interactor must not see half way.
	spot.interacted.connect(
		func(_actor: Node) -> void: system().enter.call_deferred(global_position)
	)
