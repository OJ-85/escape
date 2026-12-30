class_name DialogueScreen
extends UiScreen
## Shows a running conversation at the bottom of the screen: the speaker, the line and the
## answers. Everything on it works with a mouse, a keyboard or a gamepad.

const REVEAL: StringName = &"setting.accessibility.text_reveal"
const TEXT_SIZE: StringName = &"setting.accessibility.subtitle_size"
const WIDTH: float = 1100.0
const TEXT_HEIGHT: float = 90.0
const BOTTOM_MARGIN: float = 60.0
const DIM: float = 0.35

var runner: DialogueRunner = null

var _speaker: Label = null
var _text: Label = null
var _answers: VBoxContainer = null
var _shown: Dictionary = {}
var _revealed: float = 0.0
## The press that opened the conversation must not also answer it.
var _ready_for_input: bool = false


static func create(dialogue_runner: DialogueRunner) -> DialogueScreen:
	var screen: DialogueScreen = DialogueScreen.new()
	screen.runner = dialogue_runner
	screen.screen_id = &"dialogue"
	return screen


func _build() -> void:
	# A conversation is left by what it offers.
	content.add_to_group(UiPrompt.WAY_BACK)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_clicked)
	content.add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -BOTTOM_MARGIN
	panel.offset_bottom = -BOTTOM_MARGIN
	content.add_child(panel)
	var column: VBoxContainer = UiKit.column(14)
	column.custom_minimum_size.x = WIDTH
	panel.add_child(column)
	_speaker = UiKit.label("", UiKit.SECTION)
	_text = UiKit.label("")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(WIDTH, TEXT_HEIGHT)
	var size_name: String = Settings.value(TEXT_SIZE) as String
	var font_size: int = Content.tuning(&"ui").integer("subtitles.size." + size_name)
	_text.add_theme_font_size_override(&"font_size", font_size)
	_answers = UiKit.column(4)
	column.add_child(_speaker)
	column.add_child(_text)
	column.add_child(_answers)
	show_now()


func _process(delta: float) -> void:
	if not _ready_for_input:
		_ready_for_input = not (
			Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"ui_accept")
		)
	if not is_revealed():
		_revealed += delta * Content.tuning(&"dialogue").number("reveal_characters_per_second")
		_apply_reveal()
	super(delta)


## `interact` started the conversation, so it also carries it on.
func _unhandled_input(event: InputEvent) -> void:
	if is_active() and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		var focused: Button = get_viewport().gui_get_focus_owner() as Button
		if focused != null and is_ancestor_of(focused):
			focused.pressed.emit()
		return
	super(event)


func is_revealed() -> bool:
	return _text.visible_characters < 0


## Shows the whole line first, and goes on with the next press.
func proceed() -> void:
	if not _ready_for_input:
		return
	if not is_revealed():
		_finish_reveal()
		return
	runner.advance()
	show_now()


func answer(index: int) -> void:
	if not _ready_for_input:
		return
	if not is_revealed():
		_finish_reveal()
		return
	runner.choose(index)
	show_now()


## Going back takes the answer that just leaves. If there is none, the player has to choose.
func _back() -> void:
	var leaving: int = runner.leaving_choice()
	if leaving >= 0:
		answer(leaving)
	elif runner.choices.is_empty():
		proceed()


func show_now() -> void:
	if runner.is_over:
		close()
		return
	# Back from a topic, the last line still stands.
	if not is_same(_shown, runner.line):
		_shown = runner.line
		_show_line()
	for old: Node in _answers.get_children():
		_answers.remove_child(old)
		old.queue_free()
	if runner.choices.is_empty():
		_add_button("dialogue.continue", proceed)
	for index: int in runner.choices.size():
		_add_button(runner.choices[index]["text_key"] as String, answer.bind(index))
	focus_something()


func _show_line() -> void:
	var speaker: StringName = runner.speaker()
	# Kept while empty, so the text does not jump.
	_speaker.text = ""
	if speaker != &"":
		_speaker.text = (Content.registry(&"npcs").get_def(speaker) as NpcDef).name_key
	_text.text = runner.line["text_key"] as String
	_revealed = 0.0
	_text.visible_characters = 0 if Settings.is_on(REVEAL) else -1


func _apply_reveal() -> void:
	if _revealed >= _text.get_total_character_count():
		_finish_reveal()
	else:
		_text.visible_characters = int(_revealed)


func _finish_reveal() -> void:
	_text.visible_characters = -1


func _add_button(text_key: String, action: Callable) -> void:
	var button: Button = UiKit.button(text_key, action)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_answers.add_child(button)


func _on_clicked(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if runner.choices.is_empty() or not is_revealed():
			proceed()
