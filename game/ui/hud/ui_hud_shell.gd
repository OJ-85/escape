class_name UiHudShell
extends UiLayer
## The display during play. Holds every entry of the `hud` slot. Registered as `scenes/hud`.

const LAYER: int = 10


func _ready() -> void:
	layer = LAYER
	super._ready()
	Extensions.attach(&"hud", root)
