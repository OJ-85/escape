class_name UiPageScreen
extends UiScreen
## A screen with a heading, a body and the button prompts below it.

const SIDE_MARGIN: int = 160
const EDGE_MARGIN: int = 56
const GAP: int = 20

var title_key: StringName = &""
var column: VBoxContainer = null


func _build() -> void:
	var margins: MarginContainer = UiKit.margins(SIDE_MARGIN, EDGE_MARGIN)
	content.add_child(margins)
	column = UiKit.column(GAP)
	margins.add_child(column)
	column.add_child(UiKit.label(title_key, UiKit.HEADING))
	var body: Control = _body()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	column.add_child(UiPrompt.footer())


## What stands between the heading and the prompts.
func _body() -> Control:
	return Control.new()


## A list that scrolls along with the focus.
static func scroll_list(rows: VBoxContainer) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inset: MarginContainer = MarginContainer.new()
	inset.add_theme_constant_override(&"margin_right", 16)
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_child(rows)
	scroll.add_child(inset)
	return scroll
