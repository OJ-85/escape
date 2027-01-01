extends CanvasLayer
## Shown over the world after the player dies, until a feature registers its own `death` scene.

const LAYER: int = 90
const OPACITY: float = 0.85


func _ready() -> void:
	layer = LAYER
	var screen: FlowScreen = FlowScreen.new()
	add_child(screen)
	screen.build(&"flow.death.title", OPACITY)
	screen.add_child(UiBackdrop.loss())
	screen.add_button(&"flow.death.load", _load)
	screen.add_button(&"flow.to_menu", _leave)


func _load() -> void:
	(Services.other(&"flow") as FlowService).load_newest()


func _leave() -> void:
	(Services.other(&"flow") as FlowService).open_menu()
