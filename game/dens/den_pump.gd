class_name DenPump
extends DenPart
## A `den_pump` marker: runs the water of the den off, for good. The whole den hears it.


func _ready() -> void:
	show_sprite(&"sprite.millrace.pump")
	var spot: Interactable = add_interactable(
		&"dens.pump", number("water.pump_hold_seconds"), 0.9, Vector2.ZERO
	)
	spot.condition = func(_actor: Node) -> bool: return not _state().is_drained
	spot.interacted.connect(func(_actor: Node) -> void: start())


func start() -> void:
	_state().is_drained = true
	Services.audio.play_at(&"sfx.dens.pump", global_position, level())
	Events.ui.toast_requested.emit(&"dens.drained", {})
	be_heard(&"noise.dens.pump")


func _state() -> DenState:
	return den().state_of(den().def.id)
