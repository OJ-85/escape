class_name DenDrop
extends DenPart
## A `den_drop line=<name>` marker: a hole in the floor that leads to the `den_landing` with the
## same line. Nobody climbs back up, and nobody comes down after the player.


func _ready() -> void:
	show_sprite(&"sprite.dens.shaft")
	lie_flat()
	var spot: Interactable = add_interactable(
		&"dens.drop", number("drop.hold_seconds"), 0.8, Vector2.ZERO
	)
	spot.interacted.connect(
		func(_actor: Node) -> void: den().fall.call_deferred(marker.text("line"))
	)
