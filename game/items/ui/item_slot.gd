class_name ItemSlot
extends Button
## One slot of an ItemGrid on screen. Shows its stack; the owner decides what a press does.

signal dropped_on(from: ItemSlot, to: ItemSlot)
## Right click: the quick action for this slot.
signal quick_used(slot: ItemSlot)

const SIDE: float = 84.0
const ICON_MARGIN: float = 8.0
const LABEL_SIZE: int = 18
const DIMMED: Color = Color(1.0, 1.0, 1.0, 0.35)
const MARK_COLOUR: Color = Color(0.79, 0.64, 0.35)

var grid: ItemGrid = null
var index: int = 0
## Draws a frame: the slot in the hand, or the one being moved.
var marked: bool = false:
	set(value):
		marked = value
		queue_redraw()

var _icon: TextureRect = TextureRect.new()
var _count: Label = Label.new()
var _hint: Label = Label.new()


static func create(slot_grid: ItemGrid, slot_index: int, hint: String = "") -> ItemSlot:
	var slot: ItemSlot = ItemSlot.new()
	slot.grid = slot_grid
	slot.index = slot_index
	slot._hint.text = hint
	return slot


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(_icon, ICON_MARGIN)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_place(_hint, ICON_MARGIN)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_place(_count, ICON_MARGIN / 2.0)
	for label: Label in [_hint, _count]:
		label.add_theme_font_size_override(&"font_size", LABEL_SIZE)
		label.add_theme_constant_override(&"outline_size", 6)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)


func _ready() -> void:
	refresh()


func _draw() -> void:
	if marked:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), MARK_COLOUR, false, 4.0)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		grab_focus()
		quick_used.emit(self)
		accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if stack() == null:
		return null
	var preview: TextureRect = TextureRect.new()
	preview.texture = _icon.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(SIDE, SIDE)
	set_drag_preview(preview)
	return self


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is ItemSlot


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	dropped_on.emit(data as ItemSlot, self)


func stack() -> ItemStack:
	return grid.at(index)


func refresh() -> void:
	var shown: ItemStack = stack()
	_icon.texture = Assets.texture(ItemDef.of(shown).icon) if shown != null else null
	_count.text = str(shown.count) if shown != null and shown.count > 1 else ""
	_hint.modulate = DIMMED if shown == null else Color.WHITE


func _place(child: Control, margin: float) -> void:
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(child)
	child.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(margin)
	)
