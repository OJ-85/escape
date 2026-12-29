class_name TradeSlot
extends ItemSlot
## A slot on the trading screen: what is in it, the price of one, and how many are on the table.

const BAR: float = 5.0
const REFUSED: Color = Color(1.0, 1.0, 1.0, 0.3)

var _deal: TradeDeal = null
var _on_table: Label = Label.new()


static func create_for(deal: TradeDeal, slot_grid: ItemGrid, slot_index: int) -> TradeSlot:
	var slot: TradeSlot = TradeSlot.new()
	slot._deal = deal
	slot.grid = slot_grid
	slot.index = slot_index
	return slot


func _init() -> void:
	super()
	_on_table.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_on_table.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_on_table.add_theme_font_size_override(&"font_size", LABEL_SIZE + 4)
	_on_table.add_theme_constant_override(&"outline_size", 8)
	_on_table.add_theme_color_override(&"font_color", MARK_COLOUR)
	_on_table.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_place(_on_table, ICON_MARGIN / 2.0)


## A bar and not a frame, because a frame is what the focus looks like.
func _draw() -> void:
	if marked:
		draw_rect(Rect2(0.0, size.y - BAR, size.x, BAR), MARK_COLOUR)


func refresh() -> void:
	super()
	var count: int = _deal.chosen(grid, index)
	var price: int = _deal.price(grid, index)
	marked = count > 0
	_on_table.text = "+%d" % count if count > 0 else ""
	_hint.text = str(price) if price > 0 else ""
	_icon.modulate = REFUSED if stack() != null and price == 0 else Color.WHITE


## Things are chosen here, not moved.
func _get_drag_data(_at_position: Vector2) -> Variant:
	return null
