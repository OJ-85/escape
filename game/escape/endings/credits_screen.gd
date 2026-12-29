class_name CreditsScreen
extends UiScreen
## The names, rolling by. After an escape, and an entry of the main menu.

const WIDTH: float = 900.0
const SECTION_GAP: float = 64.0

## Where the roll begins, for screenshots.
var start_at: float = 0.0
## Off for screenshots, where one frame more or less would move every line.
var rolls: bool = true

var _roll: VBoxContainer = null
var _offset: float = 0.0


func _init() -> void:
	super()
	screen_id = &"credits"


func is_at_end() -> bool:
	return _offset >= _length()


func _build() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.7)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(shade)
	_roll = UiKit.column(6)
	_roll.custom_minimum_size.x = WIDTH
	content.add_child(_roll)
	_add("ui.title", UiKit.TITLE)
	var data: Dictionary = CreditsData.read()
	for section: Dictionary in data["sections"]:
		_space()
		_add(section["title_key"] as String, UiKit.SECTION)
		for who: String in section["names"]:
			_add(who, UiKit.STRONG).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if section.has("note_key"):
			_add(section["note_key"] as String, UiKit.CAPTION)
	_space()
	_add(data["closing_key"] as String)
	var margins: MarginContainer = UiKit.margins(60, 48)
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(margins)
	var line: HBoxContainer = UiKit.row(24)
	line.size_flags_vertical = Control.SIZE_SHRINK_END
	line.size_flags_horizontal = Control.SIZE_SHRINK_END
	margins.add_child(line)
	line.add_child(UiKit.button("credits.licences", func() -> void: push(LicencesScreen.new())))
	line.add_child(UiKit.button("credits.close", close))
	_offset = start_at
	_place()


func _process(delta: float) -> void:
	super(delta)
	if not is_active():
		return
	var tuning: TuningTable = Content.tuning(&"endings")
	var speed: float = tuning.number("credits.pixels_per_second") if rolls else 0.0
	if Input.is_action_pressed(&"ui_down"):
		speed *= tuning.number("credits.fast_factor")
	elif Input.is_action_pressed(&"ui_up"):
		speed *= -tuning.number("credits.fast_factor")
	_offset = clampf(_offset + speed * delta, 0.0, _length())
	_place()


## Closing comes first, so that one press is enough to leave.
func _first_focus() -> Control:
	return content.find_children("*", "Button", true, false).back() as Control


## Until the closing line stands in the middle of the screen, where it stays.
func _length() -> float:
	return _roll.size.y + size.y * 0.1


## Starts with the title already in view.
func _place() -> void:
	_roll.position = Vector2((size.x - _roll.size.x) / 2.0, size.y * 0.6 - _offset)


func _add(text: String, variation: StringName = &"") -> Label:
	var label: Label = UiKit.label(text, variation)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roll.add_child(label)
	return label


func _space() -> void:
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = SECTION_GAP
	_roll.add_child(gap)
