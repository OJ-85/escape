class_name WeaponBenchPanel
extends HBoxContainer
## The page of the workbench where the player repairs weapons and changes their mods. In the
## `workbench_panels` slot. Left are the weapons carried, right is what can be done with one.

const GAP: int = 32
const LIST_WIDTH: float = 420.0

var _inventory: InventoryComponent = null
## The stack that is worked on. Kept by identity, because slots may change.
var _chosen: ItemStack = null
var _list: VBoxContainer = UiKit.column(8)
var _work: VBoxContainer = UiKit.column(12)


func _init() -> void:
	add_theme_constant_override(&"separation", GAP)
	var scroll: ScrollContainer = UiPageScreen.scroll_list(_list)
	scroll.custom_minimum_size.x = LIST_WIDTH
	add_child(scroll)
	_work.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var work_scroll: ScrollContainer = UiPageScreen.scroll_list(_work)
	work_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(work_scroll)
	visibility_changed.connect(_on_visibility_changed)


func _ready() -> void:
	refresh()


## Shows the weapons that the player carries now.
func refresh() -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	_inventory = InventoryComponent.of(player) if player != null else null
	var stacks: Array[ItemStack] = _weapons()
	if _chosen not in stacks:
		_chosen = null if stacks.is_empty() else stacks[0]
	var focus: int = _focused_index()
	_empty(_list)
	_empty(_work)
	if stacks.is_empty():
		_list.add_child(UiKit.label("weapons.bench.none"))
		return
	for stack: ItemStack in stacks:
		_list.add_child(_weapon_button(stack))
	_show_work(WeaponStack.of(_chosen))
	_restore_focus(focus)


func _weapons() -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	if _inventory == null:
		return result
	for grid: ItemGrid in [_inventory.hotbar, _inventory.backpack]:
		for index: int in grid.size():
			if WeaponDef.of(grid.at(index)) != null:
				result.append(grid.at(index))
	return result


# --- Building


func _weapon_button(stack: ItemStack) -> Button:
	var weapon: WeaponStack = WeaponStack.of(stack)
	var button: Button = _button(
		&"weapons.bench.weapon",
		_choose.bind(stack),
		{"item": _name_of(stack.item_id), "condition": roundi(weapon.condition() * 100.0)}
	)
	button.toggle_mode = true
	button.set_pressed_no_signal(stack == _chosen)
	return button


func _show_work(weapon: WeaponStack) -> void:
	_work.add_child(UiColumnHeading.create(_name_of(weapon.stack.item_id)))
	var text: Label = UiKit.label(String(ItemDef.of(weapon.stack).desc_key))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_work.add_child(text)
	_work.add_child(UiKit.label("weapons.bench.condition", UiKit.SECTION))
	_work.add_child(_repair_button(weapon))
	_work.add_child(UiKit.label("weapons.bench.mods", UiKit.SECTION))
	for slot: int in WeaponStack.SLOTS:
		_work.add_child(_slot_button(weapon, slot))
	_work.add_child(UiKit.label("weapons.bench.carried", UiKit.SECTION))
	var count: int = 0
	for def: ContentDef in Content.registry(&"weapon_mods").all():
		var mod: WeaponModDef = def as WeaponModDef
		if _inventory.at_hand(WeaponModDef.item_of(mod.id)) > 0 and weapon.accepts(mod):
			_work.add_child(_mod_button(weapon, mod))
			count += 1
	if count == 0:
		_work.add_child(UiKit.label("weapons.bench.no_mods", UiKit.CAPTION))


func _repair_button(weapon: WeaponStack) -> Button:
	var cost: Dictionary[StringName, int] = weapon.repair_cost()
	if cost.is_empty():
		var idle: Button = _button(&"weapons.bench.as_new", refresh)
		idle.disabled = true
		return idle
	var parts: PackedStringArray = []
	var affordable: bool = true
	for id: StringName in cost:
		var have: int = _inventory.at_hand(id)
		affordable = affordable and have >= cost[id]
		var values: Dictionary = {"item": _name_of(id), "have": have, "need": cost[id]}
		parts.append(Localization.text(&"weapons.bench.cost", values))
	var button: Button = _button(
		&"weapons.bench.repair", _repair.bind(weapon), {"cost": ", ".join(parts)}
	)
	button.disabled = not affordable
	return button


func _slot_button(weapon: WeaponStack, slot: int) -> Button:
	var mod: WeaponModDef = weapon.mods()[slot]
	if mod == null:
		var free_slot: Button = _button(&"weapons.bench.free_slot", refresh)
		free_slot.disabled = true
		return free_slot
	return _button(
		&"weapons.bench.remove",
		_remove.bind(weapon, slot),
		{"item": _name_of(WeaponModDef.item_of(mod.id))}
	)


func _mod_button(weapon: WeaponStack, mod: WeaponModDef) -> Button:
	var item: StringName = WeaponModDef.item_of(mod.id)
	var button: Button = _button(
		&"weapons.bench.fit", _fit.bind(weapon, mod), {"item": _name_of(item)}
	)
	var about: String = Localization.text((Content.items.get_def(item) as ItemDef).desc_key)
	UiTooltip.attach(button, func() -> PackedStringArray: return [about])
	button.disabled = weapon.mods().find(null) < 0
	return button


func _button(key: StringName, action: Callable, values: Dictionary = {}) -> Button:
	var button: Button = UiKit.button(Localization.text(key, values), action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return UiKit.let_wrap(button)


# --- Work


func _choose(stack: ItemStack) -> void:
	_chosen = stack
	_done.call_deferred()


func _repair(weapon: WeaponStack) -> void:
	if weapon.repair(_inventory):
		Services.audio.play_ui(&"sfx.items.equip")
	_done.call_deferred()


func _fit(weapon: WeaponStack, mod: WeaponModDef) -> void:
	weapon.fit(weapon.mods().find(null), mod, _inventory)
	_done.call_deferred()


func _remove(weapon: WeaponStack, slot: int) -> void:
	if not weapon.remove(slot, _inventory):
		var item: StringName = WeaponModDef.item_of(weapon.mods()[slot].id)
		Events.ui.toast_requested.emit(&"items.full", {"item": _name_of(item)})
	_done.call_deferred()


## Deferred, because the button that was pressed is replaced.
func _done() -> void:
	var hands: WeaponHands = WeaponHands.of(_inventory)
	if hands != null:
		hands.refresh()
	refresh()


func _on_visibility_changed() -> void:
	if is_node_ready() and is_visible_in_tree():
		refresh()


# --- Focus


## Position of the focused button among all of them, or -1.
func _focused_index() -> int:
	return _buttons().find(get_viewport().gui_get_focus_owner() as Button)


## A gamepad has to stay where it was after the page is built again.
func _restore_focus(index: int) -> void:
	if index < 0:
		return
	var buttons: Array[Button] = _buttons()
	for step: int in buttons.size():
		var button: Button = buttons[posmod(index - step, buttons.size())]
		if not button.disabled:
			button.grab_focus()
			return


func _buttons() -> Array[Button]:
	var result: Array[Button] = []
	for column: VBoxContainer in [_list, _work]:
		for child: Node in column.get_children():
			if child is Button and not child.is_queued_for_deletion():
				result.append(child as Button)
	return result


func _empty(column: VBoxContainer) -> void:
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()


func _name_of(item_id: StringName) -> String:
	return Localization.text((Content.items.get_def(item_id) as ItemDef).name_key)
