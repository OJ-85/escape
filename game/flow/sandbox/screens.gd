extends Node
## Shows one of the plain default screens. Change `screen` to see another one.

const SCRIPTS: Dictionary[StringName, String] = {
	&"menu": "res://game/flow/default_menu.gd",
	&"loading": "res://game/flow/loading_screen.gd",
	&"death": "res://game/flow/default_death.gd",
	&"ending": "res://game/flow/default_ending.gd",
}
const LOADING_PROGRESS: float = 0.4

@export var screen: StringName = &"menu"

var _shown: Node = null


func _ready() -> void:
	_show()


func golden_setup(params: Dictionary) -> void:
	# The loading screen draws a piece of advice.
	seed(1)
	screen = StringName(params["screen"] as String)
	_show()


func _show() -> void:
	if _shown != null:
		_shown.free()
	_shown = (load(SCRIPTS[screen]) as GDScript).new() as Node
	add_child(_shown)
	if _shown is LoadingScreen:
		(_shown as LoadingScreen).set_progress(LOADING_PROGRESS)
