class_name TradeScreen
extends UiScreen
## Barter: their goods on the left, the player's on the right, and what both sides are worth in
## between. Everything on it works with a mouse, a keyboard or a gamepad.

const GAP: int = 8
const ROW_GAP: int = 16
const SECTION_GAP: int = 32
const MIDDLE_WIDTH: float = 340.0
const DETAIL_HEIGHT: float = 84.0
const STOCK_HEIGHT: float = 480.0
## Kept free around the panel.
const EDGE: float = 24.0
const DIM: float = 0.7
const SOUND_DEAL: StringName = &"sfx.trade.deal"

var deal: TradeDeal = null

var _hours: int = 0
var _slots: Array[TradeSlot] = []
var _current: TradeSlot = null
var _centre: CenterContainer = CenterContainer.new()
var _panel: PanelContainer = PanelContainer.new()
var _theirs: VBoxContainer = UiKit.column(GAP)
var _ours: VBoxContainer = UiKit.column(GAP)
var _asked: Label = UiKit.plain_label("", UiKit.HEADING)
var _offered: Label = UiKit.plain_label("", UiKit.HEADING)
var _verdict: Label = UiKit.plain_label("")
var _name: Label = UiKit.label("", UiKit.STRONG)
var _facts: Label = UiKit.plain_label("", UiKit.STRONG)
var _price: Label = UiKit.plain_label("", UiKit.CAPTION)
var _description: Label = UiKit.label("")
var _agree: Button = null
var _clear: Button = null


static func create(new_deal: TradeDeal, hours_to_delivery: int) -> TradeScreen:
	var screen: TradeScreen = TradeScreen.new()
	screen.deal = new_deal
	screen.screen_id = &"trade"
	screen._hours = hours_to_delivery
	return screen


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(dim)
	content.add_child(_centre)
	_panel.theme_type_variation = &"DialogPanel"
	_centre.add_child(_panel)
	var rows: VBoxContainer = UiKit.column(ROW_GAP)
	_panel.add_child(rows)
	var sides: HBoxContainer = UiKit.row(SECTION_GAP)
	rows.add_child(sides)
	sides.add_child(_theirs)
	sides.add_child(_middle())
	sides.add_child(_ours)
	var detail: VBoxContainer = UiKit.column(2)
	detail.custom_minimum_size.y = DETAIL_HEIGHT
	var heading: HBoxContainer = UiKit.row(ROW_GAP)
	heading.add_child(_name)
	heading.add_child(_facts)
	heading.add_child(_price)
	detail.add_child(heading)
	detail.add_child(_description)
	rows.add_child(detail)
	var prompts: HBoxContainer = UiKit.row(36)
	prompts.add_child(UiPrompt.create(&"ui_accept", &"trade.screen.one"))
	prompts.add_child(UiPrompt.create(&"interact", &"trade.screen.all"))
	prompts.add_child(UiPrompt.create(&"ui_cancel", &"ui.prompt.back"))
	rows.add_child(prompts)
	_fill()
	deal.changed.connect(refresh)
	resized.connect(_fit)
	_panel.minimum_size_changed.connect(_fit)
	_fit()


## Two grids side by side are wide, so on a small screen or with a large interface the whole
## panel shrinks until it fits.
func _fit() -> void:
	var needed: Vector2 = _panel.get_combined_minimum_size() + Vector2.ONE * EDGE * 2.0
	var share: float = minf(minf(size.x / needed.x, size.y / needed.y), 1.0)
	_centre.scale = Vector2.ONE * share
	_centre.size = size / share


## `interact` puts the whole stack on the table, or takes it back.
func _unhandled_input(event: InputEvent) -> void:
	if is_active() and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if _current != null and _current.has_focus():
			toggle(_current)
		return
	super(event)


func slot_of(grid: ItemGrid, index: int) -> TradeSlot:
	for slot: TradeSlot in _slots:
		if slot.grid == grid and slot.index == index:
			return slot
	return null


func add_one(slot: TradeSlot) -> void:
	_put(slot, 1)


func toggle(slot: TradeSlot) -> void:
	var count: int = deal.chosen(slot.grid, slot.index)
	if count > 0:
		_put(slot, -count)
	elif slot.stack() != null:
		_put(slot, slot.stack().count)


func close_deal() -> void:
	if not deal.close():
		Services.audio.play_ui(&"sfx.ui.error")
		return
	Services.audio.play_ui(SOUND_DEAL)
	# The stock may have grown.
	_fill()
	_slots[0].grab_focus()


func refresh() -> void:
	for slot: TradeSlot in _slots:
		slot.refresh()
	_asked.text = str(deal.asked())
	_offered.text = str(deal.offered())
	var problem: StringName = deal.problem()
	var extra: int = deal.offered() - deal.asked()
	if problem == TradeDeal.NOTHING:
		problem = &"trade.screen.help"
	if problem != &"":
		_verdict.text = Localization.text(problem)
	elif extra > 0:
		_verdict.text = Localization.text(&"trade.screen.extra", {"points": extra})
	else:
		_verdict.text = Localization.text(&"trade.screen.ready")
	_agree.disabled = problem != &""
	_clear.disabled = deal.asked() + deal.offered() == 0
	_show_detail()


func _first_focus() -> Control:
	return _slots[0]


func _put(slot: TradeSlot, count: int) -> void:
	var moved: int = deal.add(slot.grid, slot.index, count)
	Services.audio.play_ui(UiKit.SOUND_ACCEPT if moved != 0 else &"sfx.ui.error")


func _middle() -> VBoxContainer:
	var middle: VBoxContainer = UiKit.column(GAP)
	middle.custom_minimum_size.x = MIDDLE_WIDTH
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(_centred(UiKit.label("trade.screen.asked", UiKit.SECTION)))
	middle.add_child(_centred(_asked))
	middle.add_child(_centred(UiKit.label("trade.screen.offered", UiKit.SECTION)))
	middle.add_child(_centred(_offered))
	_verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Kept at three lines, so the buttons do not jump.
	_verdict.custom_minimum_size = Vector2(MIDDLE_WIDTH, 100.0)
	middle.add_child(_centred(_verdict))
	_agree = UiKit.button("trade.screen.close_deal", close_deal)
	_clear = UiKit.button("trade.screen.clear", deal.clear)
	middle.add_child(_agree)
	middle.add_child(_clear)
	return middle


func _centred(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _fill() -> void:
	_slots.clear()
	_current = null
	for side: VBoxContainer in [_theirs, _ours]:
		for old: Node in side.get_children():
			side.remove_child(old)
			old.queue_free()
	var person: NpcDef = Content.registry(&"npcs").get_def(deal.trader.npc) as NpcDef
	var title: String = Localization.text(
		&"trade.screen.theirs", {"name": Localization.text(person.name_key)}
	)
	_theirs.add_child(UiKit.plain_label(title, UiKit.SECTION))
	var shelves: VBoxContainer = UiKit.column(0)
	var scroll: ScrollContainer = UiPageScreen.scroll_list(shelves)
	scroll.custom_minimum_size = Vector2(
		deal.stock.columns * (ItemSlot.SIDE + GAP) + SECTION_GAP, STOCK_HEIGHT
	)
	_theirs.add_child(scroll)
	_add_grid(shelves, deal.stock)
	var delivery: String = Localization.text(&"trade.screen.delivery", {"hours": _hours})
	_theirs.add_child(UiKit.plain_label(delivery, UiKit.CAPTION))
	_ours.add_child(UiKit.label("items.screen.backpack", UiKit.SECTION))
	_add_grid(_ours, deal.inventory.backpack)
	_ours.add_child(UiKit.label("items.screen.hotbar", UiKit.SECTION))
	_add_grid(_ours, deal.inventory.hotbar)
	refresh()


func _add_grid(side: VBoxContainer, grid: ItemGrid) -> void:
	var cells: GridContainer = GridContainer.new()
	cells.columns = grid.columns
	cells.add_theme_constant_override(&"h_separation", GAP)
	cells.add_theme_constant_override(&"v_separation", GAP)
	side.add_child(cells)
	for index: int in grid.size():
		var slot: TradeSlot = TradeSlot.create_for(deal, grid, index)
		slot.pressed.connect(add_one.bind(slot))
		slot.quick_used.connect(func(_slot: ItemSlot) -> void: toggle(slot))
		slot.focus_entered.connect(_on_slot_focused.bind(slot))
		UiKit.focus_on_hover(slot)
		UiTooltip.attach(slot, _tips_of.bind(slot))
		cells.add_child(slot)
		_slots.append(slot)


func _tips_of(slot: TradeSlot) -> PackedStringArray:
	return ItemTips.lines_of(slot.stack(), deal.inventory)


func _show_detail() -> void:
	var stack: ItemStack = _current.stack() if _current != null else null
	_name.text = ""
	_facts.text = ""
	_price.text = ""
	_description.text = ""
	if stack == null:
		return
	var def: ItemDef = ItemDef.of(stack)
	_name.text = def.name_key
	_facts.text = ItemFacts.line_of(stack)
	_description.text = def.desc_key
	var points: int = deal.price(_current.grid, _current.index)
	if points > 0:
		_price.text = Localization.text(&"trade.screen.price", {"points": points})
	else:
		_price.text = Localization.text(&"trade.screen.not_wanted")


func _on_slot_focused(slot: TradeSlot) -> void:
	_current = slot
	_show_detail()
