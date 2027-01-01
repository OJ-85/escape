class_name EscapeBoardScreen
extends UiPageScreen
## The escape board: a card for every known way out, and a sheet with what the one in focus
## needs, what is done and who can help.

const DIM: float = 0.88
const CARD_WIDTH: float = 368.0
const HALVES_GAP: int = 48

var shown: StringName = &""

var _escape: EscapeSystem = null
var _cards: VBoxContainer = UiKit.column(26)
var _sheet: EscapeSheet = EscapeSheet.new()
var _actions: HBoxContainer = UiKit.row(20)
var _deadline: Label = null
var _string: Control = Control.new()


func _init() -> void:
	super()
	screen_id = &"escape_board"
	title_key = &"escape.board.title"
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.025, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	move_child(dim, 0)


## The names of the buttons below the sheet, for tests.
func actions() -> Array[StringName]:
	var result: Array[StringName] = []
	for node: Node in _actions.get_children():
		result.append(node.name)
	return result


## Presses one of them.
func act(action: StringName) -> void:
	(_actions.get_node(NodePath(action)) as Button).pressed.emit()


func _build() -> void:
	super()
	# At large scale, give the page the space usually left at its edges.
	content.resized.connect(_fit_paper)
	_fit_paper()


func _fit_paper() -> void:
	var margins := column.get_parent() as MarginContainer
	var small := content.size.x < 1500.
	for side: String in ["left", "right"]:
		margins.add_theme_constant_override("margin_" + side, 36 if small else SIDE_MARGIN)
	for side: String in ["top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 24 if small else EDGE_MARGIN)


func _body() -> Control:
	_escape = EscapeSystem.current(get_tree())
	var column_of_all: VBoxContainer = UiKit.column(20)
	_deadline = UiKit.plain_label("", UiKit.STRONG)
	column_of_all.add_child(_deadline)
	var cork: PanelContainer = PanelContainer.new()
	cork.add_theme_stylebox_override(&"panel", _cork_style())
	cork.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column_of_all.add_child(cork)
	var halves: HBoxContainer = UiKit.row(HALVES_GAP)
	cork.add_child(halves)
	var left: ScrollContainer = scroll_list(_cards)
	left.custom_minimum_size.x = CARD_WIDTH
	halves.add_child(left)
	var right: VBoxContainer = UiKit.column(24)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(right)
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_sheet)
	right.add_child(_actions)
	_string.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_string.draw.connect(_draw_string)
	cork.add_child(_string)
	left.get_v_scroll_bar().value_changed.connect(
		func(_value: float) -> void: _string.queue_redraw()
	)
	halves.resized.connect(_string.queue_redraw)
	_cards.sort_children.connect(_string.queue_redraw)
	_fill()
	return column_of_all


func _fill() -> void:
	_show_deadline()
	for old: Node in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	var routes: Array[RouteDef] = _escape.on_board()
	var ids: Array[StringName] = []
	ids.assign(routes.map(func(def: RouteDef) -> StringName: return def.id))
	if shown not in ids:
		shown = _escape.chosen if _escape.chosen in ids else &""
	if shown == &"" and not ids.is_empty():
		shown = ids[0]
	for def: RouteDef in routes:
		_cards.add_child(_card(def))
	_sheet.visible = shown != &""
	if shown != &"":
		_show_route(shown)
	else:
		var hint: Label = UiKit.label("escape.board.empty")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var scrap := PanelContainer.new()
		scrap.add_theme_stylebox_override(&"panel", EscapeSheet.clipping(36))
		hint.add_theme_color_override(&"font_color", EscapeSheet.INK)
		scrap.add_child(hint)
		_cards.add_child(scrap)


func _card(def: RouteDef) -> Button:
	var state: StringName = _escape.state_of(def.id)
	var card: Button = UiKit.button("", _on_card_pressed)
	card.name = String(def.id).replace(".", "_")
	card.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card.text = (
		"%s\n%s"
		% [Localization.text(def.name_key), Localization.text(EscapeSheet.state_key(state))]
	)
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	EscapeSheet.make_paper(card, def.id)
	card.focus_entered.connect(_show_route.bind(def.id))
	card.set_meta(&"route", def.id)
	return card


func _show_route(id: StringName) -> void:
	shown = id
	_sheet.show_route(_escape, RouteDef.find(id))
	_fill_actions()
	_string.queue_redraw()


func _fill_actions() -> void:
	for old: Node in _actions.get_children():
		_actions.remove_child(old)
		old.queue_free()
	var state: StringName = _escape.state_of(shown)
	if state == EscapeSystem.READY:
		_add_action(&"Begin", "escape.board.begin", _ask_to_begin)
	if state == EscapeSystem.KNOWN:
		_add_action(&"Choose", "escape.board.choose", _escape.choose.bind(shown))
	if _escape.packable(shown) > 0:
		_add_action(&"Pack", "escape.board.pack", _escape.pack.bind(shown))
	if _escape.has_packed(shown) and state != EscapeSystem.UNDERWAY:
		_add_action(&"Unpack", "escape.board.unpack", _escape.unpack.bind(shown))


func _add_action(action: StringName, text_key: String, done: Callable) -> void:
	var button: Button = UiKit.button(text_key, _act.bind(done))
	button.name = action
	_actions.add_child(button)


## Fills the board again, because an action changes what can be done next.
func _act(done: Callable) -> void:
	done.call()
	if is_queued_for_deletion() or not is_active():
		return
	_fill()
	_focus_card.call_deferred()


func _ask_to_begin() -> void:
	var question: UiConfirm = UiConfirm.create(
		&"escape.board.begin", &"escape.board.begin_question", &"escape.board.begin"
	)
	question.confirmed.connect(
		func() -> void:
			_escape.begin(shown)
			close()
	)
	push(question)


## Choosing a card goes on to what can be done with it.
func _on_card_pressed() -> void:
	var first: Control = UiKit.first_focus(_actions)
	if first != null:
		first.grab_focus()


func _first_focus() -> Control:
	var card: Button = _card_of(shown)
	return card if card != null else super()


func _focus_card() -> void:
	focus_something()


func _card_of(id: StringName) -> Button:
	for node: Node in _cards.get_children():
		if node.has_meta(&"route") and node.get_meta(&"route") == id:
			return node as Button
	return null


func _show_deadline() -> void:
	var clock: CauterizeClock = _escape.clock
	_deadline.visible = clock.is_known and (clock.is_running() or clock.is_stopped)
	if clock.is_stopped:
		_deadline.text = Localization.text(&"escape.board.stopped")
		return
	var days: Dictionary = {"day": clock.day(), "days": maxi(clock.days_left(), 0)}
	_deadline.text = Localization.text(&"escape.board.deadline", days)


## A string from the card of the plan to its sheet, and a pin in every paper.
func _draw_string() -> void:
	var colour: Color = get_theme_color(&"accent", &"Palette")
	var to_local: Transform2D = _string.get_global_transform().affine_inverse()
	var pins: Array[Vector2] = []
	var plan: Vector2 = Vector2.INF
	var list: Rect2 = (_cards.get_parent().get_parent() as Control).get_global_rect()
	for node: Node in _cards.get_children():
		if not node.has_meta(&"route"):
			continue
		var card: Control = node as Control
		var pin: Vector2 = card.get_global_transform() * Vector2(card.size.x - 26.0, 18.0)
		if not list.has_point(pin):
			continue
		pins.append(to_local * pin)
		if node.get_meta(&"route") == _escape.chosen and shown == _escape.chosen:
			plan = pins.back()
	if _sheet.visible:
		var pin: Vector2 = to_local * (_sheet.get_global_transform() * Vector2(30.0, 22.0))
		pins.append(pin)
		if plan.is_finite():
			var cord := PackedVector2Array()
			for i: int in 17:
				var t := i / 16.
				cord.append(plan.lerp(pin, t) + Vector2(0, 12 * sin(PI * t)))
			_string.draw_polyline(cord, Color("422915"), 6., true)
			_string.draw_polyline(cord, colour, 3., true)
	for pin: Vector2 in pins:
		_string.draw_circle(pin + Vector2(2.0, 3.0), 8.0, Color(0.0, 0.0, 0.0, 0.35))
		_string.draw_circle(pin, 9.0, Color("442f1c"))
		_string.draw_circle(pin, 7.0, colour)
		_string.draw_circle(pin - Vector2(2, 2), 3., Color("f7dfb4"))


static func _cork_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = Assets.texture(&"sprite.plates.cork")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 28)
	style.set_content_margin_all(40)
	return style
