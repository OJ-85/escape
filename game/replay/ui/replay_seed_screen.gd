class_name ReplaySeedScreen
extends UiPageScreen
## Where a run code is typed. The letters are also buttons, because a gamepad cannot type and a
## phone hides half of the screen behind its keyboard.

signal chosen(text: String)

const WIDTH: float = 860.0
const COLUMNS: int = 8
const KEY_SIZE: Vector2 = Vector2(96, 58)
const LONGEST: int = 40

var words: LineEdit = LineEdit.new()
var keys: GridContainer = GridContainer.new()

var _about: Label = UiKit.plain_label("")


static func create(text: String) -> ReplaySeedScreen:
	var screen: ReplaySeedScreen = ReplaySeedScreen.new()
	screen.words.text = text
	return screen


## What a text stands for, in a sentence.
static func about(code: ReplayCode) -> String:
	match code.kind:
		ReplayCode.Kind.EMPTY:
			return Localization.text(&"replay.seed.any.about")
		ReplayCode.Kind.BROKEN:
			return Localization.text(&"replay.seed.broken")
		ReplayCode.Kind.WORDS:
			return Localization.text(&"replay.seed.words")
	var mode: String = Localization.text(StringName("progression.mode." + code.mode))
	if code.has_open_clock:
		mode += ", " + Localization.text(&"replay.rules.open_clock")
	return Localization.text(&"replay.seed.code", {"rules": mode})


func _init() -> void:
	super()
	screen_id = &"replay_seed"
	title_key = &"replay.seed.enter"


## Adds one character as the letters on the screen do, with the dash of a code in its place.
func type(letter: String) -> void:
	if words.text.length() >= LONGEST:
		return
	words.text += letter
	if words.text.length() == ReplayCode.DASH_AT + 1 and not words.text.contains(ReplayCode.DASH):
		words.text = words.text.insert(ReplayCode.DASH_AT, ReplayCode.DASH)
	_refresh()


func delete_last() -> void:
	words.text = words.text.left(-1).trim_suffix(ReplayCode.DASH)
	_refresh()


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(18)
	rows.custom_minimum_size.x = WIDTH
	rows.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.placeholder_text = "replay.seed.placeholder"
	words.max_length = LONGEST
	words.text_changed.connect(func(_text: String) -> void: _refresh())
	words.text_submitted.connect(func(_text: String) -> void: _use())
	# A gamepad would be caught in the field.
	if UiService.current().is_gamepad():
		words.focus_mode = Control.FOCUS_CLICK
	rows.add_child(words)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size.y = 64.0
	rows.add_child(_about)
	keys.columns = COLUMNS
	rows.add_child(keys)
	for letter: String in ReplayCode.LETTERS:
		var key: Button = UiKit.button(letter, type.bind(letter))
		key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		key.custom_minimum_size = KEY_SIZE
		keys.add_child(key)
	var actions: HBoxContainer = UiKit.row(12)
	actions.add_child(UiKit.button("replay.seed.use", _use))
	actions.add_child(UiKit.button("replay.seed.delete", delete_last))
	actions.add_child(UiKit.button("replay.seed.clear", _clear))
	rows.add_child(actions)
	_refresh()
	words.ready.connect(func() -> void: words.caret_column = words.text.length())
	return scroll_list(rows)


func _first_focus() -> Control:
	return keys.get_child(0) if words.focus_mode == Control.FOCUS_CLICK else words


func _refresh() -> void:
	_about.text = about(ReplayCode.read(words.text))


func _clear() -> void:
	words.text = ""
	_refresh()


func _use() -> void:
	chosen.emit(words.text)
	close()
