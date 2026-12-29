class_name ItemHotbar
extends HBoxContainer
## The hotbar on the display. Hidden while it is empty, to keep the screen clear.

const BOTTOM_MARGIN: int = 24

var _inventory: InventoryComponent = null
var _slots: Array[ItemSlot] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, BOTTOM_MARGIN
	)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	Events.player.spawned.connect(_follow)
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player != null:
		_follow(player)


func _follow(player: Node2D) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if inventory == null or inventory == _inventory:
		return
	for slot: ItemSlot in _slots:
		slot.queue_free()
	_slots.clear()
	_inventory = inventory
	for index: int in inventory.hotbar.size():
		var slot: ItemSlot = ItemSlot.create(inventory.hotbar, index, str(index + 1))
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(slot)
		_slots.append(slot)
	inventory.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = not _inventory.hotbar.is_empty()
	for slot: ItemSlot in _slots:
		slot.refresh()
		slot.marked = slot.index == _inventory.selected
