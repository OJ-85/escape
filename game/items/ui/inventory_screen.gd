class_name InventoryScreen
extends Control
## The backpack, the hotbar, worn equipment and an open container. The game is paused while
## it is open. Every action works with a mouse, a keyboard or a gamepad.
##
## Pressing a slot lifts its stack and pressing another puts it there. Dragging does the same.

const GROUP: StringName = &"items_inventory_screen"
const SCREEN: StringName = &"inventory"
const GAP: int = 8
const SECTION_GAP: int = 28
const DETAIL_HEIGHT: float = 76.0
## Left free above and below the panel.
const EDGE: float = 8.0
const BACKDROP: Color = Color(0.0, 0.0, 0.0, 0.6)
const MUTED: Color = Color(0.62, 0.6, 0.55)

const USE: StringName = &"items.screen.use"
const EQUIP: StringName = &"items.screen.equip"
const STOW: StringName = &"items.screen.stow"
const TRANSFER: StringName = &"items.screen.transfer"

var inventory: InventoryComponent = null
## The open container, or null.
var storage: ItemStorage = null

var _slots: Array[ItemSlot] = []
## The slot that the action buttons work on: the last one with focus.
var _current: ItemSlot = null
var _lifted: ItemSlot = null
var _lifted_count: int = 0
## The press that opened a container must not also act on its first slot.
var _interact_ready: bool = false

var _panel: PanelContainer = PanelContainer.new()
var _rows: VBoxContainer = VBoxContainer.new()
var _scroll: ScrollContainer = ScrollContainer.new()
## Leaves room for the bar while the slots scroll.
var _inset: MarginContainer = MarginContainer.new()
var _sections: HBoxContainer = HBoxContainer.new()
var _name: Label = UiKit.label("", UiKit.STRONG)
var _facts: Label = UiKit.plain_label("", UiKit.STRONG)
var _description: Label = Label.new()
var _lift_label: Label = UiKit.label("items.screen.lift")
var _actions: HFlowContainer = HFlowContainer.new()
var _primary: Button = null
var _split: Button = null
var _drop: Button = null
var _take_all: Button = null
var _store: Button = null
var _glyphs: Array[UiGlyph] = []


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Events.items.container_opened.connect(_on_container_opened)
	Events.app.flow_changed.connect(_on_flow_changed)
	resized.connect(_fit_height)


func _process(_delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed(&"inventory"):
			open()
		return
	if Input.is_action_just_pressed(&"inventory"):
		close()
	# Waits for the release, so the same press does not also dodge or open the pause menu.
	elif Input.is_action_just_released(&"ui_cancel") or Input.is_action_just_released(&"pause"):
		if _lifted != null:
			_put_down()
		else:
			close()
	elif not Input.is_action_pressed(&"interact"):
		_interact_ready = true
	elif _interact_ready:
		_interact_ready = false
		quick_use(_current)


## The pause menu must not react to the key that closes this screen.
func _input(event: InputEvent) -> void:
	if visible and event.is_action(&"pause"):
		get_viewport().set_input_as_handled()


## Shows the player's inventory, beside a container if one is given.
func open(container: ItemStorage = null) -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	if visible or player == null or GameFlow.state != GameFlow.State.PLAYING:
		return
	inventory = InventoryComponent.of(player)
	if inventory == null:
		return
	storage = container
	_interact_ready = false
	_fill_sections()
	for grid: ItemGrid in _grids():
		grid.changed.connect(_refresh)
	visible = true
	GameFlow.change_to(GameFlow.State.PAUSED)
	Events.ui.screen_opened.emit(SCREEN)
	_slots[0].grab_focus()
	_refresh()
	_fit_height()


func close() -> void:
	if not visible:
		return
	_hide()
	if GameFlow.state == GameFlow.State.PAUSED:
		GameFlow.change_to(GameFlow.State.PLAYING)


func slot_of(grid: ItemGrid, index: int) -> ItemSlot:
	for slot: ItemSlot in _slots:
		if slot.grid == grid and slot.index == index:
			return slot
	return null


## The most likely action for a slot: use, equip, put away, or move to or from a container.
func quick_use(slot: ItemSlot) -> void:
	if slot != null and slot.stack() != null:
		var id: StringName = slot.stack().item_id
		var action: StringName = TRANSFER if storage != null else _primary_action(slot)
		_act(slot, action)
		_follow(slot, id, action)


func _act(slot: ItemSlot, action: StringName) -> void:
	_put_down()
	match action:
		TRANSFER:
			_transfer(slot)
		USE:
			inventory.use(slot.grid, slot.index)
		EQUIP:
			inventory.equip(slot.grid, slot.index)
		STOW:
			inventory.stow(slot.grid, slot.index)


## An empty slot is no use to anybody: the selection goes along with what was put on or put
## away, and otherwise to the next thing.
func _follow(slot: ItemSlot, id: StringName, action: StringName) -> void:
	if inventory == null or slot.stack() != null:
		return
	var target: ItemSlot = null
	if action in [EQUIP, STOW]:
		target = _find(func(other: ItemSlot) -> bool: return other.stack().item_id == id)
	if target == null:
		target = _find(
			func(other: ItemSlot) -> bool:
				return other.grid == slot.grid and other.index > slot.index
		)
	if target == null:
		target = _find(func(other: ItemSlot) -> bool: return other.grid == slot.grid)
	if target != null:
		target.grab_focus()


## The first slot that holds something and passes the check.
func _find(passes: Callable) -> ItemSlot:
	for slot: ItemSlot in _slots:
		if slot.stack() != null and passes.call(slot) as bool:
			return slot
	return null


## Everything that is only good for making things goes into the stash.
func store_materials() -> void:
	_put_down()
	for grid: ItemGrid in [inventory.backpack, inventory.hotbar]:
		for index: int in grid.size():
			var def: ItemDef = ItemDef.of(grid.at(index))
			if def != null and def.category == &"material":
				grid.transfer(index, storage.grid)


func take_all() -> void:
	_put_down()
	if storage != null:
		inventory.take_all_from(storage.grid)


func _primary_action(slot: ItemSlot) -> StringName:
	var def: ItemDef = ItemDef.of(slot.stack())
	if def == null:
		return USE
	if storage != null and slot.grid == storage.grid:
		return TRANSFER
	if slot.grid == inventory.equipment:
		return STOW
	if def.is_usable():
		return USE
	if slot.grid == inventory.hotbar:
		return STOW
	return EQUIP if def.is_holdable() or def.equip_slot != &"" else USE


func _transfer(slot: ItemSlot) -> void:
	if slot.grid == storage.grid:
		inventory.take_from(storage.grid, slot.index)
	else:
		slot.grid.transfer(slot.index, storage.grid)


# --- Moving stacks by hand


func _on_slot_pressed(slot: ItemSlot) -> void:
	if _lifted == null:
		if slot.stack() != null:
			_lift(slot, slot.stack().count)
		return
	var from: ItemSlot = _lifted
	var count: int = _lifted_count
	_put_down()
	inventory.move(from.grid, from.index, slot.grid, slot.index, count)


func _on_slot_dropped(from: ItemSlot, to: ItemSlot) -> void:
	_put_down()
	inventory.move(from.grid, from.index, to.grid, to.index)


func _lift(slot: ItemSlot, count: int) -> void:
	_lifted = slot
	_lifted_count = count
	_refresh()


func _put_down() -> void:
	_lifted = null
	_lifted_count = 0
	_refresh()


# --- Action buttons


func _on_primary() -> void:
	_act(_current, _primary_action(_current))
	_current.grab_focus()


func _on_split() -> void:
	var stack: ItemStack = _current.stack()
	if stack != null and stack.count > 1:
		_lift(_current, floori(stack.count / 2.0))
	_current.grab_focus()


func _on_drop() -> void:
	var count: int = _lifted_count if _lifted == _current else -1
	_put_down()
	inventory.drop(_current.grid, _current.index, count)
	_current.grab_focus()


func _on_sort() -> void:
	_put_down()
	inventory.backpack.sort()


func _on_slot_focused(slot: ItemSlot) -> void:
	_current = slot
	_refresh()


# --- Events from elsewhere


func _on_container_opened(actor: Node, container: Node) -> void:
	if actor.is_in_group(Groups.PLAYER):
		open(ItemStorage.of(container))


## Loading a game or leaving to the menu ends the pause without asking this screen.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if visible and GameFlow.state != GameFlow.State.PAUSED:
		_hide()


func _hide() -> void:
	visible = false
	for grid: ItemGrid in _grids():
		grid.changed.disconnect(_refresh)
	_lifted = null
	_current = null
	inventory = null
	storage = null
	Events.ui.screen_closed.emit(SCREEN)


# --- Layout


func _grids() -> Array[ItemGrid]:
	var result: Array[ItemGrid] = inventory.grids()
	if storage != null:
		result.append(storage.grid)
	return result


func _refresh() -> void:
	if inventory == null or _current == null:
		return
	for slot: ItemSlot in _slots:
		slot.refresh()
		var in_hand: bool = slot.grid == inventory.hotbar and slot.index == inventory.selected
		slot.marked = slot == _lifted if _lifted != null else in_hand
	var stack: ItemStack = _current.stack()
	var def: ItemDef = ItemDef.of(stack)
	_name.text = def.name_key if def != null else &""
	_facts.text = ItemFacts.line_of(stack)
	_lift_label.text = &"items.screen.put" if _lifted != null else &"items.screen.lift"
	_description.text = def.desc_key if def != null else &"items.screen.empty"
	var action: StringName = _primary_action(_current)
	var can_act: bool = def != null and (action != USE or def.is_usable())
	_primary.text = action
	_primary.disabled = not can_act
	_split.disabled = stack == null or stack.count < 2
	_drop.disabled = def == null or not def.can_drop()
	_take_all.visible = storage != null
	_take_all.disabled = storage != null and storage.grid.is_empty()
	_store.visible = storage != null and storage.takes_materials
	for glyph: UiGlyph in _glyphs:
		glyph.visible = not UiService.is_touch
	_lift_label.visible = not UiService.is_touch


## With many rows or large text the slots scroll, so that the buttons below stay in view.
## The panel is as wide as its longest line, but a long text wraps before the edge of the screen.
func _fit_width() -> void:
	var padding: float = _panel.get_theme_stylebox(&"panel").get_minimum_size().x
	var room: float = size.x - EDGE * 2.0 - padding
	var wanted: float = -GAP
	for child: Node in _actions.get_children():
		var control: Control = child as Control
		if control.visible:
			wanted += control.get_combined_minimum_size().x + GAP
	_actions.custom_minimum_size.x = minf(wanted, room)
	var font: Font = _description.get_theme_font(&"font")
	var letters: int = _description.get_theme_font_size(&"font_size")
	var line: float = (
		font.get_string_size(tr(_description.text), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	)
	_description.custom_minimum_size.x = minf(ceilf(line) + 1.0, room)


func _fit_height() -> void:
	if not visible:
		return
	_fit_width()
	var wanted: Vector2 = _sections.get_combined_minimum_size()
	_rows.add_theme_constant_override(&"separation", SECTION_GAP)
	_scroll.custom_minimum_size.y = 0.0
	if _panel.get_combined_minimum_size().y + wanted.y > size.y - EDGE * 2.0:
		# Moving everything together may be enough.
		_rows.add_theme_constant_override(&"separation", GAP)
	var others: float = _panel.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var room: float = size.y - others - EDGE * 2.0
	_scroll.custom_minimum_size.y = minf(wanted.y, room)
	_inset.add_theme_constant_override(&"margin_right", SECTION_GAP if wanted.y > room else 0)


func _build() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_panel.theme_type_variation = &"DialogPanel"
	centre.add_child(_panel)
	_panel.add_child(_rows)
	_sections.add_theme_constant_override(&"separation", SECTION_GAP)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inset.add_child(_sections)
	_scroll.add_child(_inset)
	_rows.add_child(_scroll)

	var detail: VBoxContainer = VBoxContainer.new()
	detail.custom_minimum_size.y = DETAIL_HEIGHT
	_rows.add_child(detail)
	var title: HBoxContainer = UiKit.row(SECTION_GAP)
	title.add_child(_name)
	title.add_child(_facts)
	detail.add_child(title)
	_description.add_theme_color_override(&"font_color", MUTED)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.minimum_size_changed.connect(_fit_height, CONNECT_DEFERRED)
	detail.add_child(_description)

	_actions.add_theme_constant_override(&"h_separation", GAP)
	_actions.add_theme_constant_override(&"v_separation", GAP)
	_rows.add_child(_actions)
	_add_glyph(_actions, &"interact")
	_primary = _add_action(_actions, USE, _on_primary)
	_add_glyph(_actions, &"ui_accept")
	_actions.add_child(_lift_label)
	_split = _add_action(_actions, &"items.screen.split", _on_split)
	_drop = _add_action(_actions, &"items.screen.drop", _on_drop)
	_take_all = _add_action(_actions, &"items.screen.take_all", take_all)
	_store = _add_action(_actions, &"items.screen.store_materials", store_materials)
	_add_action(_actions, &"items.screen.sort", _on_sort)
	_add_glyph(_actions, &"ui_cancel")
	_add_action(_actions, &"items.screen.close", close).add_to_group(UiPrompt.WAY_BACK)


func _add_action(row: Container, key: StringName, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.pressed.connect(action)
	row.add_child(button)
	return button


func _add_glyph(row: Container, action: StringName) -> void:
	var glyph: UiGlyph = UiGlyph.create(action)
	_glyphs.append(glyph)
	row.add_child(glyph)


func _fill_sections() -> void:
	_slots.clear()
	for old: Node in _sections.get_children():
		_sections.remove_child(old)
		old.queue_free()
	if storage != null:
		_add_grid(_add_section(), storage.title_key, storage.grid)
	var carried: VBoxContainer = _add_section()
	_add_grid(carried, &"items.screen.backpack", inventory.backpack)
	_add_grid(carried, &"items.screen.hotbar", inventory.hotbar)
	_add_grid(_add_section(), &"items.screen.equipment", inventory.equipment)


func _tips_of(slot: ItemSlot) -> PackedStringArray:
	return ItemTips.lines_of(slot.stack(), inventory)


func _add_section() -> VBoxContainer:
	var section: VBoxContainer = VBoxContainer.new()
	section.add_theme_constant_override(&"separation", GAP)
	_sections.add_child(section)
	return section


func _add_grid(section: VBoxContainer, title_key: StringName, grid: ItemGrid) -> void:
	section.add_child(UiKit.label(title_key, UiKit.SECTION))
	var cells: GridContainer = GridContainer.new()
	cells.columns = 1 if grid == inventory.equipment else grid.columns
	cells.add_theme_constant_override(&"h_separation", GAP)
	cells.add_theme_constant_override(&"v_separation", GAP)
	section.add_child(cells)
	for index: int in grid.size():
		var hint: String = ""
		if grid == inventory.hotbar:
			hint = str(index + 1)
		elif grid == inventory.equipment:
			hint = Localization.text(
				StringName("items.slot." + InventoryComponent.EQUIPMENT_SLOTS[index])
			)
		var slot: ItemSlot = ItemSlot.create(grid, index, hint)
		slot.pressed.connect(_on_slot_pressed.bind(slot))
		slot.focus_entered.connect(_on_slot_focused.bind(slot))
		slot.dropped_on.connect(_on_slot_dropped)
		slot.quick_used.connect(quick_use)
		UiTooltip.attach(slot, _tips_of.bind(slot))
		cells.add_child(slot)
		_slots.append(slot)
