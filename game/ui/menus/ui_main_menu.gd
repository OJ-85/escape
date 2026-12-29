class_name UiMainMenu
extends UiLayer
## The first screen of the game: the title over a view of the containment line.

const LAYER: int = 40

var screen: UiMainMenuScreen = null
var backdrop: UiBackdrop = null


func _ready() -> void:
	layer = LAYER
	super._ready()
	backdrop = UiBackdrop.new()
	root.add_child(backdrop)
	screen = UiMainMenuScreen.new()
	root.add_child(screen)
	var flow: Object = UiRun.flow()
	if flow != null and flow.has_signal(&"load_failed"):
		flow.connect(&"load_failed", _on_load_failed)


func _process(_delta: float) -> void:
	backdrop.dimmed = not screen.is_active()


func _on_load_failed(text_key: StringName) -> void:
	screen.top().push(UiConfirm.create(&"ui.saves.failed", text_key))
