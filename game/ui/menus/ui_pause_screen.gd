class_name UiPauseScreen
extends UiScreen
## The pause menu: its own page, and a page for each entry of the `pause_tabs` slot. An entry of
## the slot `pause_menu` is a screen of its own, opened from the first page.

const DIM: float = 0.82
const MENU_WIDTH: float = 420.0
const SLOT: StringName = &"pause_menu"

var tabs: UiTabs = null

var _dim: ColorRect = ColorRect.new()


func _init() -> void:
	super._init()
	screen_id = &"pause"
	_dim.color = Color(0.02, 0.022, 0.025, DIM)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	move_child(_dim, 0)


func _build() -> void:
	var margins: MarginContainer = UiKit.margins(UiPageScreen.SIDE_MARGIN, UiPageScreen.EDGE_MARGIN)
	content.add_child(margins)
	var column: VBoxContainer = UiKit.column(UiPageScreen.GAP)
	margins.add_child(column)
	tabs = UiTabs.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	tabs.add_page(&"ui.pause.title", _menu_page())
	for entry: ExtensionEntry in Extensions.entries(&"pause_tabs"):
		var page: Control = entry.create() as Control
		if page != null:
			tabs.add_page(StringName(entry.params.get("title_key", "") as String), page)
	column.add_child(UiPrompt.footer())


func _first_focus() -> Control:
	return UiKit.first_focus(tabs)


func _menu_page() -> Control:
	var page: VBoxContainer = UiKit.column(2)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(UiKit.label("ui.pause.title", UiKit.HEADING))
	page.add_child(UiKit.plain_label(UiClock.text(), UiKit.CAPTION))
	_add(page, "ui.pause.resume", close)
	_add(page, "ui.menu.settings", func() -> void: push(UiSettingsScreen.new()))
	_add(page, "photo.title", _open_photo)
	for entry: ExtensionEntry in Extensions.entries(SLOT):
		if UiMainMenuScreen.is_offered(entry):
			_add(
				page,
				entry.params["title_key"] as String,
				func() -> void: push(entry.create() as UiScreen)
			)
	var leave: Button = _add(page, "ui.pause.menu", _ask.bind(&"ui.pause.menu", UiRun.open_menu))
	leave.disabled = UiRun.flow() == null
	leave.focus_mode = Control.FOCUS_NONE if leave.disabled else Control.FOCUS_ALL
	if UiRun.can_quit():
		_add(page, "ui.menu.quit", _ask.bind(&"ui.menu.quit", UiRun.quit_game))
	return page


func _add(page: VBoxContainer, key: String, action: Callable) -> Button:
	var button: Button = UiKit.button(key, action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.x = MENU_WIDTH
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	page.add_child(button)
	return button


## The photo mode shows the game itself, so nothing may lie over it.
func _open_photo() -> void:
	_dim.visible = false
	push(PhotoScreen.new())


func _resumed() -> void:
	_dim.visible = true


func _ask(action_key: StringName, action: Callable) -> void:
	var question: UiConfirm = UiConfirm.create(action_key, &"ui.pause.leave_text", action_key)
	question.confirmed.connect(_leave.bind(action))
	push(question)


func _leave(action: Callable) -> void:
	if UiRun.save_before_leaving():
		action.call()
		return
	var question: UiConfirm = UiConfirm.create(
		&"ui.pause.not_saved", &"ui.pause.not_saved_text", &"ui.pause.leave_anyway"
	)
	question.confirmed.connect(action)
	push(question)
