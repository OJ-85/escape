class_name EndingReplayScreen
extends UiScreen
## The slides of an ending once more, from the main menu.

var _pages: Array[EndingSlide] = []


static func create(pages: Array[EndingSlide]) -> EndingReplayScreen:
	var screen: EndingReplayScreen = EndingReplayScreen.new()
	screen.screen_id = &"ending_replay"
	screen._pages = pages
	return screen


func _ready() -> void:
	super()
	var view: EndingView = EndingView.new()
	add_child(view)
	move_child(view, 0)
	view.show_slide(_pages[0], 0.0)
	var slides: EndingSlidesScreen = EndingSlidesScreen.create(_pages)
	slides.turned.connect(view.show_slide)
	push(slides)


func _resumed() -> void:
	close()
