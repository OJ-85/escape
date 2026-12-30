class_name ReplayRunScreen
extends UiPageScreen
## The numbers and the code of one run: of the one being played, unless it gets another.

const WIDTH: float = 980.0

var run: ReplayRun = null


static func create(of: ReplayRun) -> ReplayRunScreen:
	var screen: ReplayRunScreen = ReplayRunScreen.new()
	screen.run = of
	screen.title_key = &"replay.past.one"
	return screen


func _init() -> void:
	super()
	screen_id = &"replay_run"
	title_key = &"replay.run.title"


## In the pause menu, but not in a sandbox.
func is_available() -> bool:
	return ReplayService.is_in_run()


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(16)
	rows.custom_minimum_size.x = WIDTH
	rows.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var shown: ReplayRun = run if run != null else ReplayService.current().snapshot()
	rows.add_child(UiKit.plain_label(shown.title(), UiKit.SECTION))
	rows.add_child(ReplayFacts.create(shown))
	var about: Label = UiKit.label("replay.code.about", UiKit.CAPTION)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(about)
	return scroll_list(rows)
