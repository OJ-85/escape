extends Sandbox
## The interface over a small room. The lever has to be held and shows a notification.


func _ready() -> void:
	super._ready()
	var lever: Interactable = find_child("Interactable", true, false) as Interactable
	lever.interacted.connect(
		func(_actor: Node) -> void:
			Events.ui.toast_requested.emit(&"ui.sandbox.toast", {})
			Events.ui.subtitle_requested.emit(&"ui.sandbox.speaker", &"ui.sandbox.subtitle", 5.0)
	)


## Also draws at the size of the real game, which stretches 1080 lines to any screen.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	Settings.set_value(UiLayer.SCALE, params.get("scale", 1.0))
	# As the page of the browser version says it on a phone.
	if params.has("covers"):
		FlowBrowser.keep_clear(params["covers"] as String)
	super.golden_setup(params)


func _exit_tree() -> void:
	Settings.reset_to_default(UiLayer.SCALE)
	UiSafeArea.cover(0.0, Vector2.ZERO)
