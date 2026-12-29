class_name UiPrompt
extends HBoxContainer
## A button glyph with what it does, such as "A  Select".

const GAP: int = 10

var glyph: UiGlyph = null
var label: Label = null


static func create(action: StringName, text_key: StringName) -> UiPrompt:
	var prompt: UiPrompt = UiPrompt.new()
	prompt.glyph.action = action
	prompt.label.text = text_key
	return prompt


## The usual line at the bottom of a screen.
static func footer(with_back: bool = true) -> HBoxContainer:
	var line: HBoxContainer = UiKit.row(36)
	line.add_child(create(&"ui_accept", &"ui.prompt.select"))
	if with_back:
		line.add_child(create(&"ui_cancel", &"ui.prompt.back"))
	return line


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	glyph = UiGlyph.new()
	label = UiKit.label("")
	add_child(glyph)
	add_child(label)
