class_name ReplaySeedOptions
extends VBoxContainer
## Which state a new game is laid out from: one that nobody has seen, or that of a code or words.

var _button: Button = null
var _about: Label = UiKit.plain_label("")
var _text: String = ""


func _ready() -> void:
	UiRun.next_seed = UiRun.ANY_SEED
	custom_minimum_size.x = ModeOptions.WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 8)
	_button = UiKit.button("", _open)
	_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_button.custom_minimum_size.x = UiChoice.MINIMUM_WIDTH
	_button.clip_text = true
	add_child(UiRow.create(&"replay.seed.title", [_button] as Array[Control]))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_about)
	use("")


## A code also sets the difficulty and the clock, which stay free to change.
func use(text: String) -> void:
	_text = text.strip_edges()
	var code: ReplayCode = ReplayCode.read(_text)
	UiRun.next_seed = UiRun.ANY_SEED if code.kind == ReplayCode.Kind.EMPTY else code.run_seed
	_button.text = _text if _text != "" else Localization.text(&"replay.seed.any")
	_about.text = ReplaySeedScreen.about(code)
	if code.kind != ReplayCode.Kind.CODE:
		return
	RunMode.current().next_id = code.mode
	RunMode.current().next_open_clock = code.has_open_clock
	for option: Node in get_parent().get_children():
		if option is ModeOptions:
			(option as ModeOptions).refresh()


func _open() -> void:
	var node: Node = get_parent()
	while not node is UiScreen:
		node = node.get_parent()
	var screen: ReplaySeedScreen = ReplaySeedScreen.create(_text)
	screen.chosen.connect(use)
	(node as UiScreen).push(screen)
