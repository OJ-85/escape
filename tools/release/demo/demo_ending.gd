class_name DemoEnding
extends EndingScreen
## The end of a run in the demo: the slides, a word about the full game, then how it went.

var more: DemoMoreScreen = null

var _has_told: bool = false


func show_summary() -> void:
	if _has_told:
		super()
		return
	_has_told = true
	slides = null
	_backdrop.set_brightness(DIMMED)
	_picture.modulate = Color(DIMMED, DIMMED, DIMMED)
	more = DemoMoreScreen.new()
	more.closed.connect(show_summary)
	root.add_child(more)
