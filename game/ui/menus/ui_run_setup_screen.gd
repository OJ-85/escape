class_name UiRunSetupScreen
extends UiPageScreen
## How the new run is played, after a slot was picked: the entries of the slot
## `new_game_options`, and a button that starts it.
##
## An entry can have a method `start_question() -> UiConfirm`, for a choice that nobody should
## make by accident. Null means that there is nothing to ask.

## In the slot `scenes`: a screen that is shown before the world opens, if there is one.
const OPENING: StringName = &"opening"

var _slot: StringName = &""
var _options: VBoxContainer = null


static func create(slot: StringName) -> UiRunSetupScreen:
	var screen: UiRunSetupScreen = UiRunSetupScreen.new()
	screen._slot = slot
	screen.screen_id = &"run_setup"
	screen.title_key = &"ui.setup.title"
	return screen


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(32)
	_options = UiKit.column(24)
	Extensions.attach(&"new_game_options", _options)
	rows.add_child(_options)
	var start: Button = UiKit.button("ui.setup.start", _start, UiKit.LIST_BUTTON)
	start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(start)
	return scroll_list(rows)


func _start() -> void:
	for option: Node in _options.get_children():
		var question: UiConfirm = null
		if option.has_method(&"start_question"):
			question = option.call(&"start_question") as UiConfirm
		if question != null:
			question.confirmed.connect(_open_run)
			push(question)
			return
	_open_run()


func _open_run() -> void:
	var entry: ExtensionEntry = Extensions.pick(&"scenes", OPENING)
	if entry == null:
		UiRun.new_game(_slot)
		return
	var opening: UiScreen = entry.create() as UiScreen
	opening.connect(&"finished", UiRun.new_game.bind(_slot))
	push(opening)
