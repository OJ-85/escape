class_name UiMainMenuScreen
extends UiScreen
## The title and the entries of the main menu.

const SIDE_MARGIN: int = 160
const EDGE_MARGIN: int = 72
const MENU_WIDTH: float = 420.0
## Screens of other features, between the settings and the end.
const SLOT: StringName = &"main_menu"

var _menu: VBoxContainer = null


func _init() -> void:
	super._init()
	screen_id = &"main_menu"
	can_go_back = false


func _build() -> void:
	var margins: MarginContainer = UiKit.margins(SIDE_MARGIN, EDGE_MARGIN)
	content.add_child(margins)
	var column: VBoxContainer = UiKit.column(0)
	margins.add_child(column)
	column.add_child(UiKit.label("ui.title", UiKit.TITLE))
	column.add_child(UiKit.label("ui.tagline", UiKit.SECTION))
	var space: Control = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	_menu = UiKit.column(2)
	_menu.custom_minimum_size.x = MENU_WIDTH
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_menu)
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 40.0
	column.add_child(gap)
	column.add_child(UiPrompt.footer(false))
	_fill()


func _resumed() -> void:
	_fill()


func _fill() -> void:
	var focused: int = _focused_index()
	for old: Node in _menu.get_children():
		_menu.remove_child(old)
		old.queue_free()
	var ready_to_play: bool = UiRun.flow() != null
	_add("ui.menu.continue", UiRun.continue_game, UiRun.can_continue())
	_add("ui.menu.new_game", _open_slots.bind(true), ready_to_play)
	_add("ui.menu.load_game", _open_slots.bind(false), ready_to_play and UiRun.has_saves())
	_add("ui.menu.settings", _open_settings)
	for entry: ExtensionEntry in Extensions.entries(SLOT):
		_add_entry(entry)
	if UiRun.can_quit():
		_add("ui.menu.quit", UiRun.quit_game)
	var again: Button = _menu.get_child(focused) as Button if focused >= 0 else null
	if again != null and not again.disabled:
		again.grab_focus.call_deferred()


## The entry that was used last, so that closing a screen returns to it.
func _focused_index() -> int:
	return _last_focus.get_index() if is_instance_valid(_last_focus) else -1


func _add(key: String, action: Callable, enabled: bool = true) -> void:
	var button: Button = UiKit.button(key, action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	_menu.add_child(button)


func _add_entry(entry: ExtensionEntry) -> void:
	if is_offered(entry):
		_add(entry.params["title_key"] as String, _open_entry.bind(entry))


## A screen may have nothing to show yet, and says so with `is_available()`.
static func is_offered(entry: ExtensionEntry) -> bool:
	var screen: UiScreen = entry.create() as UiScreen
	var result: bool = (
		not screen.has_method(&"is_available") or screen.call(&"is_available") as bool
	)
	screen.free()
	return result


func _open_entry(entry: ExtensionEntry) -> void:
	push(entry.create() as UiScreen)


func _open_slots(for_new_game: bool) -> void:
	push(UiSlotsScreen.create(for_new_game))


func _open_settings() -> void:
	push(UiSettingsScreen.new())
