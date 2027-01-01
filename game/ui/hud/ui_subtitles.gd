class_name UiSubtitles
extends VBoxContainer
## Spoken lines at the bottom of the screen, with the speaker's name. The newest is lowest.

const GROUP: StringName = &"ui_subtitles"
const ENABLED: StringName = &"setting.accessibility.subtitles"
const TEXT_SIZE: StringName = &"setting.accessibility.subtitle_size"
const WIDTH: float = 1000.0
const GAP: int = 6
const PADDING: float = 32.0

## Seconds left for each line, in the order of the children.
var _left: Array[float] = []
var _tuning: TuningTable = Content.tuning(&"ui")


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override(&"separation", GAP)
	Events.ui.subtitle_requested.connect(_show_line)


## Takes away what is being said, when somebody hangs up.
func clear() -> void:
	while not _left.is_empty():
		_remove(0)


func _process(delta: float) -> void:
	for index: int in range(_left.size() - 1, -1, -1):
		_left[index] -= delta
		if _left[index] <= 0.0:
			_remove(index)


func _show_line(speaker_key: StringName, text_key: StringName, seconds: float) -> void:
	if not Settings.is_on(ENABLED):
		return
	if _left.size() >= _tuning.integer("subtitles.max_lines"):
		_remove(0)
	add_child(_line(speaker_key, text_key))
	_left.append(seconds)


func _remove(index: int) -> void:
	_left.remove_at(index)
	var line: Node = get_child(index)
	remove_child(line)
	line.queue_free()


func _line(speaker_key: StringName, text_key: StringName) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var text: RichTextLabel = RichTextLabel.new()
	var font_size: int = _tuning.integer("subtitles.size." + (Settings.value(TEXT_SIZE) as String))
	text.add_theme_font_size_override(&"normal_font_size", font_size)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var speaker: String = Localization.text(speaker_key) + "   " if speaker_key != &"" else ""
	var spoken: String = Localization.text(text_key)
	text.push_color(get_theme_color(&"accent", &"Palette"))
	text.add_text(speaker)
	text.pop()
	text.add_text(spoken)
	panel.add_child(text)
	panel.draw.connect(UiFieldPrint.stamp.bind(panel, 2))
	# Short lines are as wide as their text. Only long ones wrap, at the full width.
	var limit: float = WIDTH - PADDING
	var font: Font = get_theme_default_font()
	var needed: Vector2 = font.get_string_size(
		speaker + spoken, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
	)
	if needed.x > limit:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = limit
	return panel
