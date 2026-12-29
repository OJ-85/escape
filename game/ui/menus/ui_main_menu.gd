class_name UiMainMenu
extends UiLayer
## The first screen of the game: the title over a view of the containment line.

const LAYER: int = 40
const MUSIC: StringName = &"music.title"

var screen: UiMainMenuScreen = null
var backdrop: UiBackdrop = null


func _ready() -> void:
	layer = LAYER
	super._ready()
	backdrop = UiBackdrop.new()
	root.add_child(backdrop)
	screen = UiMainMenuScreen.new()
	root.add_child(screen)
	# The world that was left silences the music as it closes, so ask for it after that.
	_play_music.call_deferred()
	var flow: Object = UiRun.flow()
	if flow != null and flow.has_signal(&"load_failed"):
		flow.connect(&"load_failed", _on_load_failed)
		# Not when a run ends: nobody wants that question on the way out of an ending.
		if flow.get(&"is_starting") == true and UiBrightnessScreen.is_due():
			screen.push(UiBrightnessScreen.new())


func _process(_delta: float) -> void:
	backdrop.dimmed = not screen.is_active()


## It goes on while a run loads. The world takes over from there.
func _play_music() -> void:
	Services.audio.set_music_suite(MUSIC)
	Services.audio.set_music_layer(&"explore", 1.0)


func _on_load_failed(text_key: StringName) -> void:
	screen.top().push(UiConfirm.create(&"ui.saves.failed", text_key))
