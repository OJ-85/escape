extends Node
## The help screen after a crash.

const LOG: String = "godot2026-12-30T21.14.05.log"
const FOLDER: String = "C:/Users/Player/AppData/Roaming/Escape/logs"


func _ready() -> void:
	GameFlow.force(GameFlow.State.MENU)
	var layer: UiLayer = UiLayer.new()
	add_child(layer)
	layer.root.add_child(UiBackdrop.new())
	var screen: HelpScreen = HelpScreen.new()
	screen.place = FOLDER
	screen.crashed_log = LOG
	layer.root.add_child(screen)


func golden_setup(_params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	UiService.current().use_keyboard()
